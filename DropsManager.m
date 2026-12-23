#import "DropsManager.h"
#import "Settings.h"
#import <UIKit/UIKit.h>
#import <os/log.h>
#import <os/lock.h>

#define TI_DROPS_LOG(fmt, ...) os_log(OS_LOG_DEFAULT, "[TWImmortal-Drops] " fmt, ##__VA_ARGS__)

void TI_fileLog(NSString *msg) {
    TI_writeDebugLog(@"TWImmortal-Drops", msg);
}

static NSDictionary *ti_stashedGQLHeaders = nil;
static os_unfair_lock ti_headersLock = OS_UNFAIR_LOCK_INIT;
static NSMutableSet<NSString *> *ti_claimedDropIDs = nil;
static NSMutableSet<NSString *> *ti_pendingDropIDs = nil;
static NSMutableSet<NSString *> *ti_claimedPointIDs = nil;
static NSMutableSet<NSString *> *ti_pendingPointIDs = nil;
static dispatch_source_t ti_dropsPollTimer = nil;

static dispatch_queue_t ti_dropsQueue(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create("com.turkbro.twimmortal.drops", DISPATCH_QUEUE_SERIAL);
    });
    return q;
}

static NSURLSession *ti_dropsSession(void) {
    static NSURLSession *s;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        config.timeoutIntervalForRequest = 10.0;
        config.timeoutIntervalForResource = 15.0;
        s = [NSURLSession sessionWithConfiguration:config];
    });
    return s;
}

// ─── Header Stashing ─────────────────────────────────────────────────────────

void TI_stashGQLHeaders(NSURLRequest *request) {
    if (!request || ![request.URL.host isEqualToString:@"gql.twitch.tv"]) return;
    NSDictionary *headers = request.allHTTPHeaderFields;
    if (!headers.count) return;
    
    BOOL hasAuth = NO;
    BOOL hasClientId = NO;
    BOOL hasIntegrity = NO;
    for (NSString *k in headers) {
        NSString *lk = k.lowercaseString;
        if ([lk isEqualToString:@"authorization"]) hasAuth = YES;
        else if ([lk isEqualToString:@"client-id"]) hasClientId = YES;
        else if ([lk isEqualToString:@"client-integrity"]) hasIntegrity = YES;
    }
    if (!hasAuth || !hasClientId) return;
    
    dispatch_async(ti_dropsQueue(), ^{
        BOOL existingHasIntegrity = NO;
        if (ti_stashedGQLHeaders) {
            for (NSString *k in ti_stashedGQLHeaders) {
                if ([k.lowercaseString isEqualToString:@"client-integrity"]) {
                    existingHasIntegrity = YES;
                    break;
                }
            }
            if (existingHasIntegrity && !hasIntegrity) {
                return;
            }
        }
        BOOL firstCapture = NO;
        os_unfair_lock_lock(&ti_headersLock);
        firstCapture = (ti_stashedGQLHeaders == nil);
        ti_stashedGQLHeaders = [headers copy];
        os_unfair_lock_unlock(&ti_headersLock);
        if (firstCapture) {
            TI_DROPS_LOG("Stashed GQL headers (integrity=%d)", hasIntegrity);
            TI_fileLog([NSString stringWithFormat:@"Stashed GQL headers (integrity=%d)", hasIntegrity]);
            dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                TI_checkInventoryAndClaimAll();
            });
        }
    });
}

static NSDictionary *ti_getGQLHeaders(void) {
    os_unfair_lock_lock(&ti_headersLock);
    NSDictionary *h = ti_stashedGQLHeaders;
    os_unfair_lock_unlock(&ti_headersLock);
    return h;
}

static void ti_applyGQLHeaders(NSMutableURLRequest *req, NSDictionary *headers) {
    for (NSString *k in headers) {
        NSString *lk = k.lowercaseString;
        if ([lk isEqualToString:@"content-length"] ||
            [lk isEqualToString:@"content-type"] ||
            [lk isEqualToString:@"host"]) {
            continue;
        }
        [req setValue:headers[k] forHTTPHeaderField:k];
    }
    [req setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
}

// ─── Drop Claiming Engine ───────────────────────────────────────────────────

static void ti_claimDrop(NSString *dropInstanceID, NSString *dropName) {
    if (!dropInstanceID.length) return;
    BOOL enabled = [TWImmortalSettings boolForKey:kTIAutoClaimDrops defaultValue:YES];
    if (!enabled) return;

    dispatch_async(ti_dropsQueue(), ^{
        if (!ti_claimedDropIDs) ti_claimedDropIDs = [NSMutableSet set];
        if (!ti_pendingDropIDs) ti_pendingDropIDs = [NSMutableSet set];
        if ([ti_claimedDropIDs containsObject:dropInstanceID] || [ti_pendingDropIDs containsObject:dropInstanceID]) {
            return;
        }

        NSDictionary *headers = ti_getGQLHeaders();
        if (!headers) {
            TI_DROPS_LOG("Cannot claim drop %{public}@: no GQL headers stashed yet", dropInstanceID);
            return;
        }
        [ti_pendingDropIDs addObject:dropInstanceID];
        
        NSDictionary *body = @{
            @"operationName": @"ClaimDropRewards",
            @"query": @"mutation ClaimDropRewards($dropInstanceID: ID!) { claimDropRewards(input: { dropInstanceID: $dropInstanceID }) { __typename dropInstanceID status } }",
            @"variables": @{
                @"dropInstanceID": dropInstanceID
            }
        };
        
        NSData *jsonData = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
        if (!jsonData) {
            [ti_pendingDropIDs removeObject:dropInstanceID];
            return;
        }
        
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://gql.twitch.tv/gql"]];
        req.HTTPMethod = @"POST";
        req.HTTPBody = jsonData;
        ti_applyGQLHeaders(req, headers);
        
        TI_DROPS_LOG("Sending claim for drop %{public}@ (%{public}@)", dropInstanceID, dropName ?: @"unknown");
        TI_fileLog([NSString stringWithFormat:@"Sending claim for drop %@ (%@)", dropInstanceID, dropName ?: @"unknown"]);
        
        [[ti_dropsSession() dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            NSInteger statusCode = [response isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)response).statusCode : 0;
            if (error || statusCode < 200 || statusCode >= 300 || !data.length) {
                TI_DROPS_LOG("Claim request failed for %{public}@ (HTTP %ld): %{public}@", dropInstanceID, (long)statusCode, error.localizedDescription ?: @"empty/invalid response");
                dispatch_async(ti_dropsQueue(), ^{
                    [ti_pendingDropIDs removeObject:dropInstanceID];
                });
                return;
            }

            id resObj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            BOOL hasErrors = [resObj isKindOfClass:NSDictionary.class] && [resObj[@"errors"] isKindOfClass:NSArray.class] && [resObj[@"errors"] count] > 0;
            if (![resObj isKindOfClass:NSDictionary.class] || hasErrors) {
                TI_DROPS_LOG("Claim GraphQL errors for %{public}@: %{public}@", dropInstanceID, [resObj isKindOfClass:NSDictionary.class] ? resObj[@"errors"] : @"invalid json");
                dispatch_async(ti_dropsQueue(), ^{
                    [ti_pendingDropIDs removeObject:dropInstanceID];
                });
                return;
            }
            id claimObj = [resObj[@"data"] isKindOfClass:NSDictionary.class] ? resObj[@"data"][@"claimDropRewards"] : nil;
            NSString *status = [claimObj isKindOfClass:NSDictionary.class] && [claimObj[@"status"] isKindOfClass:NSString.class] ? claimObj[@"status"] : @"";
            if (!status.length) {
                TI_DROPS_LOG("Claim response missing a valid status for %{public}@", dropInstanceID);
                dispatch_async(ti_dropsQueue(), ^{
                    [ti_pendingDropIDs removeObject:dropInstanceID];
                });
                return;
            }

            dispatch_async(ti_dropsQueue(), ^{
                [ti_pendingDropIDs removeObject:dropInstanceID];
                [ti_claimedDropIDs addObject:dropInstanceID];
            });
            TI_DROPS_LOG("Claim response for %{public}@: %{public}@", dropInstanceID, status);
            TI_fileLog([NSString stringWithFormat:@"Claim response for %@: %@", dropInstanceID, status]);
            if ([status isEqualToString:@"ELIGIBLE_FOR_ALL"] || [status isEqualToString:@"ELIGIBLE_FOR_SOME"]) {
                NSString *toastName = (dropName.length && ![dropName hasPrefix:@"PubSub"]) ? dropName : @"Reward";
                TI_showToast([NSString stringWithFormat:@"Drop claimed: %@", toastName]);
            }
        }] resume];
    });
}

// ─── Drop Byte / JSON Parsing ────────────────────────────────────────────────

void TI_checkDropsInResponse(NSData *data, NSURLRequest *request) {
    if (!data.length || ![request.URL.host isEqualToString:@"gql.twitch.tv"]) return;
    if (![TWImmortalSettings boolForKey:kTIAutoClaimDrops defaultValue:YES]) return;

    // Scan for dropInstanceID or dropCampaignsInProgress in response
    static const char needleDrop[] = "dropInstanceID";
    static const char needleDropInst[] = "drop_instance_id";
    static const char needleCampaign[] = "dropCampaignsInProgress";
    
    BOOL hasDrop = (memmem(data.bytes, data.length, needleDrop, sizeof(needleDrop) - 1) != NULL) ||
                   (memmem(data.bytes, data.length, needleDropInst, sizeof(needleDropInst) - 1) != NULL) ||
                   (memmem(data.bytes, data.length, needleCampaign, sizeof(needleCampaign) - 1) != NULL);
    if (!hasDrop) return;

    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (!json) return;

    NSArray *ops = [json isKindOfClass:NSArray.class] ? json : @[json];
    for (id op in ops) {
        if (![op isKindOfClass:NSDictionary.class]) continue;
        id opData = op[@"data"];
        if (![opData isKindOfClass:NSDictionary.class]) continue;
        
        // Check currentUser -> inventory -> dropCampaignsInProgress
        id user = opData[@"currentUser"];
        id inventory = [user isKindOfClass:NSDictionary.class] ? user[@"inventory"] : nil;
        id campaigns = [inventory isKindOfClass:NSDictionary.class] ? inventory[@"dropCampaignsInProgress"] : nil;
        if ([campaigns isKindOfClass:NSArray.class]) {
            for (id camp in campaigns) {
                if (![camp isKindOfClass:NSDictionary.class]) continue;
                id campStatus = camp[@"status"];
                if ([campStatus isKindOfClass:NSString.class] && ![campStatus isEqualToString:@"ACTIVE"]) continue;
                id drops = camp[@"timeBasedDrops"];
                if (![drops isKindOfClass:NSArray.class]) continue;
                for (id d in drops) {
                    if (![d isKindOfClass:NSDictionary.class]) continue;
                    id selfObj = d[@"self"];
                    if (![selfObj isKindOfClass:NSDictionary.class]) continue;
                    BOOL isClaimed = [selfObj[@"isClaimed"] boolValue];
                    id precond = selfObj[@"hasPreconditionsMet"];
                    if (precond && precond != [NSNull null] && ![precond boolValue]) continue;
                    NSString *dropInstID = selfObj[@"dropInstanceID"];
                    id curMin = selfObj[@"currentMinutesWatched"];
                    id reqMin = d[@"requiredMinutesWatched"];
                    BOOL progressMet = (curMin != nil && curMin != [NSNull null] && reqMin != nil && reqMin != [NSNull null] && [reqMin intValue] > 0 && [curMin intValue] >= [reqMin intValue]);
                    
                    if (!isClaimed && [dropInstID isKindOfClass:NSString.class] && dropInstID.length && progressMet) {
                        NSString *name = d[@"name"] ?: camp[@"name"];
                        TI_DROPS_LOG("Found ready drop in GQL response: %{public}@ (ID: %{public}@)", name, dropInstID);
                        ti_claimDrop(dropInstID, name);
                    }
                }
            }
        }
    }
}

void TI_checkDropsInFrame(NSString *frame) {
    if (!frame.length) return;
    if (![TWImmortalSettings boolForKey:kTIAutoClaimDrops defaultValue:YES]) return;
    if ([frame rangeOfString:@"drop-claim" options:NSCaseInsensitiveSearch].location == NSNotFound &&
        [frame rangeOfString:@"drop-progress" options:NSCaseInsensitiveSearch].location == NSNotFound) {
        return;
    }

    NSData *data = [frame dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return;
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:NSDictionary.class]) return;

    id inner = json;
    id notif = json[@"notification"];
    id pubsubStr = [notif isKindOfClass:NSDictionary.class] ? notif[@"pubsub"] : nil;
    if ([pubsubStr isKindOfClass:NSString.class]) {
        id parsed = [NSJSONSerialization JSONObjectWithData:[pubsubStr dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
        if ([parsed isKindOfClass:NSDictionary.class]) {
            inner = parsed;
        }
    }

    NSString *type = inner[@"type"];
    id innerData = inner[@"data"];
    if (![innerData isKindOfClass:NSDictionary.class]) return;

    if ([type isEqualToString:@"drop-claim"]) {
        NSString *dropID = innerData[@"drop_instance_id"] ?: innerData[@"drop_id"];
        if ([dropID isKindOfClass:NSString.class] && dropID.length) {
            TI_DROPS_LOG("Found drop-claim notification via PubSub: %{public}@", dropID);
            ti_claimDrop(dropID, @"PubSub Notification");
        }
    } else if ([type isEqualToString:@"drop-progress"]) {
        id curMin = innerData[@"current_progress_min"];
        id reqMin = innerData[@"required_progress_min"];
        if (curMin && reqMin && [reqMin intValue] > 0 && [curMin intValue] >= [reqMin intValue]) {
            NSString *dropID = innerData[@"drop_instance_id"];
            if ([dropID isKindOfClass:NSString.class] && dropID.length) {
                TI_DROPS_LOG("Found completed drop-progress via PubSub: %{public}@", dropID);
                ti_claimDrop(dropID, @"PubSub Progress");
            } else {
                TI_checkInventoryAndClaimAll();
            }
        }
    }
}

// ─── Inventory Periodic Check ────────────────────────────────────────────────

void TI_checkInventoryAndClaimAll(void) {
    if (![TWImmortalSettings boolForKey:kTIAutoClaimDrops defaultValue:YES]) return;
    NSDictionary *headers = ti_getGQLHeaders();
    if (!headers) return;

    NSDictionary *body = @{
        @"operationName": @"Drops_UserDropCampaigns",
        @"query": @"query Drops_UserDropCampaigns { currentUser { inventory { dropCampaignsInProgress { status timeBasedDrops { id name requiredMinutesWatched self { currentMinutesWatched dropInstanceID isClaimed hasPreconditionsMet } } } } } }"
    };
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    if (!jsonData) return;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://gql.twitch.tv/gql"]];
    req.HTTPMethod = @"POST";
    req.HTTPBody = jsonData;
    ti_applyGQLHeaders(req, headers);

    [[ti_dropsSession() dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        if (!error && data.length) {
            TI_checkDropsInResponse(data, req);
        }
    }] resume];
}

// ─── Channel Points Auto Claim ───────────────────────────────────────────────

static void ti_finishPointClaim(NSString *claimID, BOOL succeeded) {
    dispatch_async(ti_dropsQueue(), ^{
        if (!ti_pendingPointIDs) ti_pendingPointIDs = [NSMutableSet set];
        if (!ti_claimedPointIDs) ti_claimedPointIDs = [NSMutableSet set];
        [ti_pendingPointIDs removeObject:claimID];
        if (succeeded) [ti_claimedPointIDs addObject:claimID];
    });
}

static void ti_sendPointClaim(NSString *claimID, NSString *channelID) {
    NSDictionary *headers = ti_getGQLHeaders();
    if (!headers) {
        TI_DROPS_LOG("Cannot claim points claimID=%{public}@: no GQL headers stashed", claimID);
        TI_fileLog([NSString stringWithFormat:@"Cannot claim points claimID=%@: no GQL headers stashed", claimID]);
        ti_finishPointClaim(claimID, NO);
        return;
    }

    NSDictionary *body = @{
        @"operationName": @"ClaimChannelPoints",
        @"query": @"mutation ClaimChannelPoints($input: ClaimCommunityPointsInput!) { claimCommunityPoints(input: $input) { __typename claim { __typename id } currentPoints error { __typename code } } }",
        @"variables": @{
            @"input": @{
                @"channelID": channelID,
                @"claimID": claimID,
            }
        }
    };
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:body options:0 error:nil];
    if (!jsonData) {
        ti_finishPointClaim(claimID, NO);
        return;
    }

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://gql.twitch.tv/gql"]];
    req.HTTPMethod = @"POST";
    req.HTTPBody = jsonData;
    ti_applyGQLHeaders(req, headers);

    TI_DROPS_LOG("Claiming bonus channel points claimID=%{public}@ channel=%{public}@", claimID, channelID);
    TI_fileLog([NSString stringWithFormat:@"Claiming bonus channel points claimID=%@ channel=%@", claimID, channelID]);

    [[ti_dropsSession() dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *res, NSError *err) {
        NSInteger statusCode = [res isKindOfClass:NSHTTPURLResponse.class] ? ((NSHTTPURLResponse *)res).statusCode : 0;
        if (err || statusCode < 200 || statusCode >= 300 || !data.length) {
            TI_DROPS_LOG("Channel points claim failed (HTTP %ld): %{public}@", (long)statusCode, err.localizedDescription ?: @"empty/invalid response");
            TI_fileLog([NSString stringWithFormat:@"Channel points claim failed (HTTP %ld): %@", (long)statusCode, err.localizedDescription ?: @"empty/invalid response"]);
            ti_finishPointClaim(claimID, NO);
            return;
        }

        NSString *respStr = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        id claimPayload = ([json isKindOfClass:NSDictionary.class] && [json[@"data"] isKindOfClass:NSDictionary.class]) ? json[@"data"][@"claimCommunityPoints"] : nil;
        id claimErr = [claimPayload isKindOfClass:NSDictionary.class] ? claimPayload[@"error"] : nil;
        BOOL hasErrors = [json isKindOfClass:NSDictionary.class] && [json[@"errors"] isKindOfClass:NSArray.class] && [json[@"errors"] count] > 0;
        BOOL succeeded = [claimPayload isKindOfClass:NSDictionary.class] && (!claimErr || claimErr == [NSNull null]) && !hasErrors;
        if (!succeeded) {
            TI_DROPS_LOG("Channel points claim error (HTTP %ld): %{public}@", (long)statusCode, respStr ?: @"invalid GraphQL response");
            TI_fileLog([NSString stringWithFormat:@"Channel points claim error (HTTP %ld): %@", (long)statusCode, respStr ?: @"invalid GraphQL response"]);
            ti_finishPointClaim(claimID, NO);
            return;
        }

        ti_finishPointClaim(claimID, YES);
        TI_DROPS_LOG("Channel points claim success (HTTP %ld): %{public}@", (long)statusCode, respStr ?: @"OK");
        TI_fileLog([NSString stringWithFormat:@"Channel points claim success (HTTP %ld): %@", (long)statusCode, respStr ?: @"OK"]);
        TI_showToast(@"Channel Points bonus claimed");
    }] resume];
}

static void ti_claimPointsIfNew(NSString *claimID, NSString *channelID) {
    if (!claimID.length || !channelID.length) return;
    dispatch_async(ti_dropsQueue(), ^{
        if (!ti_pendingPointIDs) ti_pendingPointIDs = [NSMutableSet set];
        if (!ti_claimedPointIDs) ti_claimedPointIDs = [NSMutableSet set];
        if ([ti_claimedPointIDs containsObject:claimID] || [ti_pendingPointIDs containsObject:claimID]) return;
        [ti_pendingPointIDs addObject:claimID];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
            ti_sendPointClaim(claimID, channelID);
        });
    });
}

static NSString *ti_findAvailableClaimInJSON(id node, NSString *inheritedChannelID, NSString **outChannelID) {
    if ([node isKindOfClass:NSDictionary.class]) {
        NSDictionary *dict = (NSDictionary *)node;
        NSString *curChannelID = inheritedChannelID;
        NSString *typenameStr = [dict[@"__typename"] isKindOfClass:NSString.class] ? dict[@"__typename"] : nil;
        if (([typenameStr isEqualToString:@"Channel"] || [typenameStr isEqualToString:@"User"]) &&
            [dict[@"id"] isKindOfClass:NSString.class] && ((NSString *)dict[@"id"]).length) {
            curChannelID = dict[@"id"];
        } else if ([dict[@"channel"] isKindOfClass:NSDictionary.class] &&
                   [dict[@"channel"][@"id"] isKindOfClass:NSString.class] &&
                   ((NSString *)dict[@"channel"][@"id"]).length) {
            curChannelID = dict[@"channel"][@"id"];
        }

        id avail = dict[@"availableClaim"];
        if ([avail isKindOfClass:NSDictionary.class] &&
            [avail[@"id"] isKindOfClass:NSString.class] &&
            ((NSString *)avail[@"id"]).length) {
            if (outChannelID) *outChannelID = curChannelID;
            return avail[@"id"];
        }

        for (id val in dict.allValues) {
            NSString *found = ti_findAvailableClaimInJSON(val, curChannelID, outChannelID);
            if (found.length) return found;
        }
    } else if ([node isKindOfClass:NSArray.class]) {
        for (id elem in (NSArray *)node) {
            NSString *found = ti_findAvailableClaimInJSON(elem, inheritedChannelID, outChannelID);
            if (found.length) return found;
        }
    }
    return nil;
}

void TI_checkPointsInResponse(NSData *data, NSURLRequest *request) {
    if (!data.length || ![request.URL.host isEqualToString:@"gql.twitch.tv"]) return;
    if (![TWImmortalSettings boolForKey:kTIAutoClaimPoints defaultValue:YES]) return;

    static const char needle[] = "availableClaim";
    if (memmem(data.bytes, data.length, needle, sizeof(needle) - 1) == NULL) return;

    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (!json) return;

    NSString *fallbackChannelID = nil;
    if (request.HTTPBody.length) {
        id reqJson = [NSJSONSerialization JSONObjectWithData:request.HTTPBody options:0 error:nil];
        NSArray *reqOps = [reqJson isKindOfClass:NSArray.class] ? reqJson : ([reqJson isKindOfClass:NSDictionary.class] ? @[reqJson] : nil);
        for (id op in reqOps) {
            if (![op isKindOfClass:NSDictionary.class]) continue;
            id vars = op[@"variables"];
            if ([vars isKindOfClass:NSDictionary.class]) {
                id ch = vars[@"channel"] ?: vars[@"channelID"] ?: vars[@"channelId"];
                if ([ch isKindOfClass:NSString.class] && ((NSString *)ch).length) {
                    fallbackChannelID = ch;
                    break;
                }
            }
        }
    }

    NSString *channelID = nil;
    NSString *claimID = ti_findAvailableClaimInJSON(json, fallbackChannelID, &channelID);
    if (!channelID.length) channelID = fallbackChannelID;

    if (claimID.length) {
        TI_fileLog([NSString stringWithFormat:@"Found availableClaim in GQL response: claimID=%@ channelID=%@", claimID, channelID ?: @"(nil)"]);
        if (channelID.length) {
            ti_claimPointsIfNew(claimID, channelID);
        }
    }
}

void TI_checkPointsInFrame(NSString *frame) {
    if (!frame.length) return;
    if (![TWImmortalSettings boolForKey:kTIAutoClaimPoints defaultValue:YES]) return;
    if ([frame rangeOfString:@"claim-available"].location == NSNotFound) return;

    NSData *data = [frame dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return;
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if (![json isKindOfClass:NSDictionary.class]) return;

    id inner = json;
    id notif = json[@"notification"];
    id pubsubStr = [notif isKindOfClass:NSDictionary.class] ? notif[@"pubsub"] : nil;
    if ([pubsubStr isKindOfClass:NSString.class]) {
        id parsed = [NSJSONSerialization JSONObjectWithData:[pubsubStr dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
        if ([parsed isKindOfClass:NSDictionary.class]) {
            inner = parsed;
        }
    }

    if (![inner[@"type"] isEqualToString:@"claim-available"]) return;
    id claimObj = [inner[@"data"] isKindOfClass:NSDictionary.class] ? inner[@"data"][@"claim"] : nil;
    if (![claimObj isKindOfClass:NSDictionary.class]) return;

    NSString *claimID = claimObj[@"id"];
    NSString *channelID = claimObj[@"channel_id"];
    if ([claimID isKindOfClass:NSString.class] && claimID.length &&
        [channelID isKindOfClass:NSString.class] && channelID.length) {
        TI_fileLog([NSString stringWithFormat:@"Found claim-available in PubSub: claimID=%@ channelID=%@", claimID, channelID]);
        ti_claimPointsIfNew(claimID, channelID);
    }
}

// ─── Lifecycle Initialization ────────────────────────────────────────────────

void TI_initDrops(void) {
    TI_DROPS_LOG("Initializing Auto-Claim Drops & Channel Points Engine");
    
    // Set up periodic drops polling every 10 minutes
    dispatch_queue_t queue = dispatch_get_global_queue(QOS_CLASS_UTILITY, 0);
    ti_dropsPollTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    if (ti_dropsPollTimer) {
        // First check after 30 seconds, then every 10 minutes (600 seconds)
        dispatch_source_set_timer(ti_dropsPollTimer,
                                  dispatch_time(DISPATCH_TIME_NOW, (int64_t)(30 * NSEC_PER_SEC)),
                                  (uint64_t)(600 * NSEC_PER_SEC),
                                  (uint64_t)(10 * NSEC_PER_SEC));
        dispatch_source_set_event_handler(ti_dropsPollTimer, ^{
            TI_checkInventoryAndClaimAll();
        });
        dispatch_resume(ti_dropsPollTimer);
    }
}
