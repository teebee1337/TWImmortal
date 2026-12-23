#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <AVKit/AVKit.h>
#import <AudioToolbox/AudioToolbox.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <os/log.h>
#import <os/lock.h>
#import <Network/Network.h>
#import <Security/Security.h>
#import <arpa/inet.h>
#import "Settings.h"
#import "DropsManager.h"

#define TI_LOG(fmt, ...) os_log(OS_LOG_DEFAULT, "[TWImmortal] " fmt, ##__VA_ARGS__)

static void ti_log(NSString *format, ...) {
    if (![TWImmortalSettings boolForKey:kTIDebugLogging defaultValue:NO]) return;
    va_list args;
    va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);
    TI_writeDebugLog(@"TWImmortal", msg);
}

@interface AppUpdatePromptViewController : UIViewController
@end

@interface _TtC6Twitch29AppUpdatePromptViewController : UIViewController
@end

@interface _TtC6Twitch33EvolveFeedMaxWatchtimeOverlayView : UIView
@end

@interface _TtC6Twitch25AccountMenuViewController : UIViewController
@end

@interface _TtC6Twitch23FollowingViewController : UIViewController
@end

@interface _TtC6Twitch29StoryViewerListViewController : UIViewController
@end

@interface _TtC6Twitch23StoryListViewController : UIViewController
@end

@interface _TtC6Twitch37FeaturedClipsCollectionViewController : UIViewController
@end

@interface _TtC6Twitch29ClipsCollectionViewController : UIViewController
@end

@interface _TtC6Twitch27DiscoveryFeedViewController : UIViewController
@end

@interface _TtC6Twitch30DiscoveryFeedTabViewController : UIViewController
@end

@interface _TtC6Twitch41DiscoveryFeedShelfContainerViewController : UIViewController
@end

@interface _TtC6Twitch30FeaturedClipsProfileExperiment : NSObject
+ (BOOL)isEnabled;
@end

@interface _TtC6Twitch18ClipsFeedEmptyView : UIView
@end

@interface StoryCreatorHomeCalloutView : UIView
@end

@interface StoryViewerBannerView : UIView
@end

@interface StoryCreatorBannerView : UIView
@end

@interface TWChatController : NSObject
@end

@interface TWChatRaidContainer : NSObject
@end

@interface _TtC6Twitch8ChatRaid : NSObject
@end

@interface _TtC6Twitch15ChatRaidManager : NSObject
@end

@interface _TtC6Twitch25ChannelChatViewController : UIViewController
@end

@interface _TtC6Twitch28TheaterPlaybackUICoordinator : NSObject
@end

@interface TWTwitchGenericPubSubListener : NSObject
@end

@interface _TtCC6Twitch21ChannelPointsAnimator11OverlayView : UIView
@end

@interface _TtC6Apollo16URLSessionClient : NSObject
@end

@interface _TtC6Twitch15ChatToolbarView : UIView
@end

@interface _TtC6Twitch27ChatToolbarExtensionsButton : UIView
@end

@interface TWChatToolbarExtensionButtonImpl : UIView
@end

@interface TWTheaterPlayerRecommendationsView : UIView
- (void)stopCountdown;
- (void)didTapCancel:(id)sender;
@end

@interface _TtC6Twitch18AutoplayController : NSObject
@end

@interface TWHLSResource : NSObject
@end

@interface _TtC6Twitch31TheaterVideoContentMetadataView : UIView
- (void)followButtonPressed;
@end

@interface _TtC6Twitch15ProfileInfoView : UIView
- (void)followButtonTapped;
@end

@interface _TtCC6Twitch34LeaderboardTopTabBarViewController10FooterView : UIView
@end

@interface _TtC6Twitch25SimpleSheetViewController : UIViewController
- (void)handleButton:(id)sender;
@end

@interface _TtC6Twitch30ChannelChatRulesViewController : _TtC6Twitch25SimpleSheetViewController
@end

@interface _TtC6Twitch16ChatRulesManager : NSObject
- (id)initWithChannelID:(unsigned int)channelID;
- (void)fetchChatRulesIfNeeded;
@end

@interface _TtC6Twitch35TheaterOptionsHostingViewController : UIViewController
- (UIView *)ti_ensureTWImmortalFooterBar;
- (void)ti_openSettingsFromTheaterOptions;
@end

@interface _TtC6Twitch31MatureContentFlaggingBannerView : UIView
@end

@interface _TtC6Twitch24MatureContentWarningView : UIView
@end

@interface _TtC6Twitch31ChannelChatConnectionController : NSObject
@end

@interface TWTwitchChatAdapter : NSObject
@end

// ─── Proxy Parser & Resource Loader ──────────────────────────────────────────

static NSDictionary *TIParseProxyAddress(NSString *address) {
    if (!address.length) return nil;
    NSString *normalized = address;
    if (![normalized hasPrefix:@"http://"] && ![normalized hasPrefix:@"https://"]) {
        normalized = [@"http://" stringByAppendingString:normalized];
    }
    NSURL *url = [NSURL URLWithString:normalized];
    if (!url.host.length) return nil;
    NSNumber *port = url.port ?: @8888;
    NSInteger portNum = port.integerValue;
    if (portNum < 1 || portNum > 65535) return nil;
    return @{
        @"host" : url.host,
        @"port" : port,
        @"user" : url.user ?: @"",
        @"pass" : url.password ?: @""
    };
}

BOOL TI_isValidProxyAddress(NSString *address) {
    NSString *trimmed = [(address ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length) return NO;
    return TIParseProxyAddress(trimmed) != nil;
}

@interface TIProxyAuthDelegate : NSObject <NSURLSessionTaskDelegate>
@property (nonatomic, copy) NSString *username;
@property (nonatomic, copy) NSString *password;
@end

@implementation TIProxyAuthDelegate

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didReceiveChallenge:(NSURLAuthenticationChallenge *)challenge completionHandler:(void (^)(NSURLSessionAuthChallengeDisposition, NSURLCredential * _Nullable))completionHandler {
    if (challenge.protectionSpace.isProxy && self.username.length > 0 && challenge.previousFailureCount == 0) {
        NSURLCredential *cred = [NSURLCredential credentialWithUser:self.username
                                                           password:(self.password ?: @"")
                                                        persistence:NSURLCredentialPersistenceNone];
        completionHandler(NSURLSessionAuthChallengeUseCredential, cred);
        return;
    }
    completionHandler(NSURLSessionAuthChallengePerformDefaultHandling, nil);
}

@end

@interface TIAssetResourceLoaderDelegate : NSObject <AVAssetResourceLoaderDelegate>
@end

static NSData *ti_filterAudioOnlyManifest(NSData *data) {
    if (!data.length || ![TWImmortalSettings boolForKey:kTIAudioOnlyMode defaultValue:NO]) {
        return data;
    }
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text.length || ![text containsString:@"audio_only"]) {
        return data;
    }
    NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<NSString *> *outLines = [NSMutableArray array];
    NSString *audioMediaLine = nil;
    NSString *audioStreamInf = nil;
    NSString *audioStreamURL = nil;

    for (NSUInteger i = 0; i < lines.count; i++) {
        NSString *line = lines[i];
        if ([line hasPrefix:@"#EXTM3U"] || [line hasPrefix:@"#EXT-X-TWITCH-"]) {
            [outLines addObject:line];
        } else if ([line hasPrefix:@"#EXT-X-MEDIA:"] && [line containsString:@"audio_only"]) {
            audioMediaLine = line;
        } else if ([line hasPrefix:@"#EXT-X-STREAM-INF:"] && [line containsString:@"audio_only"]) {
            audioStreamInf = line;
            if (i + 1 < lines.count && lines[i + 1].length > 0 && ![lines[i + 1] hasPrefix:@"#"]) {
                audioStreamURL = lines[i + 1];
            }
        }
    }

    if (audioStreamInf && audioStreamURL) {
        if (audioMediaLine) [outLines addObject:audioMediaLine];
        [outLines addObject:audioStreamInf];
        [outLines addObject:audioStreamURL];
        NSString *filtered = [[outLines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"];
        NSData *outData = [filtered dataUsingEncoding:NSUTF8StringEncoding];
        if (outData.length) return outData;
    }
    return data;
}

static NSMutableDictionary<NSString *, NSDictionary *> *ti_dohCache = nil;

static dispatch_queue_t ti_dohQueue(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create("com.turkbro.twimmortal.doh", DISPATCH_QUEUE_SERIAL);
    });
    return q;
}

static NSData *ti_buildDNSQueryA(NSString *host) {
    NSMutableData *pkt = [NSMutableData dataWithCapacity:64];
    uint16_t hdr[6] = { htons(0x1234), htons(0x0100), htons(1), 0, 0, 0 };
    [pkt appendBytes:hdr length:12];
    for (NSString *label in [host componentsSeparatedByString:@"."]) {
        NSData *ld = [label dataUsingEncoding:NSUTF8StringEncoding];
        if (!ld.length || ld.length > 63) return nil;
        uint8_t lenByte = (uint8_t)ld.length;
        [pkt appendBytes:&lenByte length:1];
        [pkt appendData:ld];
    }
    uint8_t zero = 0;
    [pkt appendBytes:&zero length:1];
    uint16_t tail[2] = { htons(1), htons(1) }; // QTYPE=A, QCLASS=IN
    [pkt appendBytes:tail length:4];
    return pkt;
}

static NSUInteger ti_skipDNSName(const uint8_t *buf, NSUInteger len, NSUInteger off) {
    while (off < len) {
        uint8_t l = buf[off];
        if (l == 0) return off + 1;
        if ((l & 0xC0) == 0xC0) return off + 2;
        off += 1 + l;
    }
    return len;
}

static NSString *ti_parseDNSResponseA(NSData *resp, uint32_t *outTTL) {
    if (resp.length < 12) return nil;
    const uint8_t *b = (const uint8_t *)resp.bytes;
    NSUInteger len = resp.length;
    uint16_t qdcount = ((uint16_t)b[4] << 8) | b[5];
    uint16_t ancount = ((uint16_t)b[6] << 8) | b[7];
    NSUInteger off = 12;
    for (uint16_t i = 0; i < qdcount && off < len; i++) {
        off = ti_skipDNSName(b, len, off) + 4;
    }
    for (uint16_t i = 0; i < ancount && off + 10 <= len; i++) {
        off = ti_skipDNSName(b, len, off);
        if (off + 10 > len) break;
        uint16_t rtype = ((uint16_t)b[off] << 8) | b[off + 1];
        uint32_t ttl = ((uint32_t)b[off + 4] << 24) | ((uint32_t)b[off + 5] << 16) | ((uint32_t)b[off + 6] << 8) | b[off + 7];
        uint16_t rdlen = ((uint16_t)b[off + 8] << 8) | b[off + 9];
        off += 10;
        if (off + rdlen > len) break;
        if (rtype == 1 && rdlen == 4) {
            char ipBuf[INET_ADDRSTRLEN] = {0};
            if (inet_ntop(AF_INET, b + off, ipBuf, sizeof(ipBuf))) {
                if (outTTL) *outTTL = ttl;
                return [NSString stringWithUTF8String:ipBuf];
            }
        }
        off += rdlen;
    }
    return nil;
}

static void ti_resolveHostViaControlDEx(NSString *host, NSString *dohURL, BOOL bypassCache, void (^completion)(NSString *ipv4)) {
    if (!host.length || !dohURL.length) {
        completion(nil);
        return;
    }
    NSString *cacheKey = [NSString stringWithFormat:@"%@|%@", dohURL, host];
    dispatch_async(ti_dohQueue(), ^{
        if (!ti_dohCache) ti_dohCache = [NSMutableDictionary dictionary];
        if (!bypassCache) {
            NSDictionary *cached = ti_dohCache[cacheKey];
            if (cached && [cached[@"exp"] doubleValue] > [NSDate timeIntervalSinceReferenceDate]) {
                completion(cached[@"ip"]);
                return;
            }
        }
        NSData *dnsQuery = ti_buildDNSQueryA(host);
        NSURL *url = [NSURL URLWithString:dohURL];
        if (!dnsQuery || !url) {
            completion(nil);
            return;
        }
        NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:url];
        req.HTTPMethod = @"POST";
        req.HTTPBody = dnsQuery;
        req.timeoutInterval = 4.0;
        [req setValue:@"application/dns-message" forHTTPHeaderField:@"Content-Type"];
        [req setValue:@"application/dns-message" forHTTPHeaderField:@"Accept"];

        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        cfg.timeoutIntervalForRequest = 4.0;
        cfg.timeoutIntervalForResource = 5.0;
        NSURLSession *sess = [NSURLSession sessionWithConfiguration:cfg];
        [[sess dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            [sess finishTasksAndInvalidate];
            if (error || !data.length) {
                completion(nil);
                return;
            }
            uint32_t ttl = 30;
            NSString *ip = ti_parseDNSResponseA(data, &ttl);
            if (ip.length) {
                uint32_t clamped = MIN(MAX(ttl, (uint32_t)10), (uint32_t)60);
                NSTimeInterval exp = [NSDate timeIntervalSinceReferenceDate] + clamped;
                dispatch_async(ti_dohQueue(), ^{
                    ti_dohCache[cacheKey] = @{@"ip": ip, @"exp": @(exp)};
                });
            }
            completion(ip);
        }] resume];
    });
}

static void ti_resolveHostViaControlD(NSString *host, NSString *dohURL, void (^completion)(NSString *ipv4)) {
    ti_resolveHostViaControlDEx(host, dohURL, NO, completion);
}

void TI_testActiveProxy(void (^completion)(BOOL ok, NSString *summary)) {
    if (!completion) return;
    void (^finish)(BOOL, NSString *) = ^(BOOL ok, NSString *summary) {
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(ok, summary);
        });
    };

    NSMutableArray<NSString *> *results = [NSMutableArray array];
    dispatch_group_t grp = dispatch_group_create();

    // 1. Test Control D endpoints
    if ([TWImmortalSettings boolForKey:kTIUseControlD defaultValue:NO]) {
        NSArray<NSString *> *urls = [TWImmortalSettings effectiveControlDURLs];
        for (NSString *dohURL in urls) {
            dispatch_group_enter(grp);
            CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
            ti_resolveHostViaControlDEx(@"usher.ttvnw.net", dohURL, YES, ^(NSString *ipv4) {
                long ms = (long)llround((CFAbsoluteTimeGetCurrent() - start) * 1000.0);
                NSURL *u = [NSURL URLWithString:dohURL];
                NSString *name = u.path.lastPathComponent.length ? u.path.lastPathComponent : u.host;
                if (ipv4.length) {
                    @synchronized (results) {
                        [results addObject:[NSString stringWithFormat:@"• Control D [%@]: Resolved -> %@ (%ld ms)", name, ipv4, ms]];
                    }
                } else {
                    @synchronized (results) {
                        [results addObject:[NSString stringWithFormat:@"• Control D [%@]: FAILED (%ld ms)", name, ms]];
                    }
                }
                dispatch_group_leave(grp);
            });
        }
    }

    // 2. Test Custom HTTP Proxies
    if ([TWImmortalSettings boolForKey:kTIUseCustomProxy defaultValue:NO]) {
        NSArray<NSString *> *proxyList = [TWImmortalSettings effectiveProxyAddresses];
        for (NSString *proxyAddr in proxyList) {
            NSDictionary *info = TIParseProxyAddress(proxyAddr);
            if (!info) continue;
            dispatch_group_enter(grp);
            CFAbsoluteTime start = CFAbsoluteTimeGetCurrent();
            NSString *label = [NSString stringWithFormat:@"%@:%@", info[@"host"], info[@"port"]];
            NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
            config.timeoutIntervalForRequest = 6.0;
            config.timeoutIntervalForResource = 8.0;
            config.connectionProxyDictionary = @{
                @"HTTPEnable" : @YES,
                @"HTTPProxy" : info[@"host"],
                @"HTTPPort" : info[@"port"],
                @"HTTPSEnable" : @YES,
                @"HTTPSProxy" : info[@"host"],
                @"HTTPSPort" : info[@"port"]
            };

            TIProxyAuthDelegate *authDelegate = nil;
            NSString *user = info[@"user"];
            NSString *pass = info[@"pass"];
            if (user.length > 0) {
                authDelegate = [[TIProxyAuthDelegate alloc] init];
                authDelegate.username = user;
                authDelegate.password = pass ?: @"";
                // Proxy credentials are supplied only in the proxy authentication challenge,
                // never as a general session header that could reach the origin server.
            }

            NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:@"https://usher.ttvnw.net/"]];
            req.HTTPMethod = @"HEAD";
            req.timeoutInterval = 6.0;

            NSURLSession *session = [NSURLSession sessionWithConfiguration:config delegate:authDelegate delegateQueue:nil];
            [[session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                [session finishTasksAndInvalidate];
                long ms = (long)llround((CFAbsoluteTimeGetCurrent() - start) * 1000.0);
                if (!error && [response isKindOfClass:[NSHTTPURLResponse class]]) {
                    NSInteger code = ((NSHTTPURLResponse *)response).statusCode;
                    @synchronized (results) {
                        [results addObject:[NSString stringWithFormat:@"• HTTP Proxy [%@]: HTTP %ld (%ld ms)", label, (long)code, ms]];
                    }
                } else {
                    NSString *reason = error ? error.localizedDescription : @"Invalid response";
                    @synchronized (results) {
                        [results addObject:[NSString stringWithFormat:@"• HTTP Proxy [%@]: FAILED (%ld ms) - %@", label, ms, reason]];
                    }
                }
                dispatch_group_leave(grp);
            }] resume];
        }
    }

    dispatch_group_notify(grp, dispatch_get_main_queue(), ^{
        if (results.count == 0) {
            finish(NO, @"No active Control D DoH or Custom HTTP Proxy routes enabled to test.");
            return;
        }
        BOOL anySuccess = NO;
        for (NSString *r in results) {
            if (![r containsString:@"FAILED"]) {
                anySuccess = YES;
                break;
            }
        }
        NSString *summary = [results componentsJoinedByString:@"\n\n"];
        finish(anySuccess, summary);
    });
}

static NSData *ti_decodeChunkedHTTPBody(NSData *raw) {
    NSMutableData *out = [NSMutableData dataWithCapacity:raw.length];
    const uint8_t *b = (const uint8_t *)raw.bytes;
    NSUInteger len = raw.length;
    NSUInteger pos = 0;
    while (pos < len) {
        NSUInteger lineEnd = pos;
        while (lineEnd + 1 < len && !(b[lineEnd] == '\r' && b[lineEnd + 1] == '\n')) {
            lineEnd++;
        }
        if (lineEnd + 1 >= len) break;
        NSString *hexStr = [[NSString alloc] initWithBytes:b + pos length:(lineEnd - pos) encoding:NSASCIIStringEncoding];
        NSRange semi = [hexStr rangeOfString:@";"];
        if (semi.location != NSNotFound) hexStr = [hexStr substringToIndex:semi.location];
        unsigned long chunkLen = strtoul(hexStr.UTF8String ?: "0", NULL, 16);
        pos = lineEnd + 2;
        if (chunkLen == 0) break;
        if (pos + chunkLen > len) {
            [out appendBytes:b + pos length:(len - pos)];
            break;
        }
        [out appendBytes:b + pos length:chunkLen];
        pos += chunkLen + 2;
    }
    return out;
}

static void ti_fetchHTTPSViaIP(NSURLRequest *request, NSString *ipv4, void (^completion)(NSData *body, NSError *error)) {
    NSURL *url = request.URL;
    NSString *host = url.host;
    if (!host.length || !ipv4.length) {
        completion(nil, [NSError errorWithDomain:@"TWImmortal" code:-1 userInfo:nil]);
        return;
    }

    NSString *path = url.path.length ? url.path : @"/";
    if (url.query.length) path = [path stringByAppendingFormat:@"?%@", url.query];

    NSMutableString *httpReq = [NSMutableString stringWithFormat:@"GET %@ HTTP/1.1\r\nHost: %@\r\nConnection: close\r\nAccept-Encoding: identity\r\n", path, host];
    NSDictionary *hdrs = request.allHTTPHeaderFields;
    for (NSString *k in hdrs) {
        NSString *lk = k.lowercaseString;
        if ([lk isEqualToString:@"host"] || [lk isEqualToString:@"connection"] || [lk isEqualToString:@"accept-encoding"]) continue;
        [httpReq appendFormat:@"%@: %@\r\n", k, hdrs[k]];
    }
    [httpReq appendString:@"\r\n"];
    NSData *reqData = [httpReq dataUsingEncoding:NSUTF8StringEncoding];

    nw_parameters_configure_protocol_block_t tlsBlock = ^(nw_protocol_options_t tls_options) {
        sec_protocol_options_t sec_opts = nw_tls_copy_sec_protocol_options(tls_options);
        sec_protocol_options_set_tls_server_name(sec_opts, host.UTF8String);
    };
    nw_parameters_t params = nw_parameters_create_secure_tcp(tlsBlock, NW_PARAMETERS_DEFAULT_CONFIGURATION);
    nw_endpoint_t endpoint = nw_endpoint_create_host(ipv4.UTF8String, "443");
    nw_connection_t conn = nw_connection_create(endpoint, params);
    dispatch_queue_t q = dispatch_queue_create("com.turkbro.twimmortal.doh.conn", DISPATCH_QUEUE_SERIAL);
    nw_connection_set_queue(conn, q);

    __block BOOL finished = NO;
    __block NSMutableData *recvBuf = [NSMutableData data];
    __block dispatch_source_t timeoutTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, q);

    __block void (^readLoop)(void) = nil;
    __weak void (^weakReadLoop)(void) = nil;

    void (^finishOnce)(NSData *, NSError *) = ^(NSData *body, NSError *err) {
        if (finished) return;
        finished = YES;
        readLoop = nil;
        if (timeoutTimer) {
            dispatch_source_cancel(timeoutTimer);
            timeoutTimer = nil;
        }
        nw_connection_cancel(conn);
        completion(body, err);
    };

    dispatch_source_set_timer(timeoutTimer, dispatch_time(DISPATCH_TIME_NOW, (int64_t)(5 * NSEC_PER_SEC)), DISPATCH_TIME_FOREVER, 0);
    dispatch_source_set_event_handler(timeoutTimer, ^{
        finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-2 userInfo:@{NSLocalizedDescriptionKey: @"Control D TLS timeout"}]);
    });
    dispatch_resume(timeoutTimer);

    readLoop = ^{
        nw_connection_receive(conn, 1, 65536, ^(dispatch_data_t content, nw_content_context_t context, bool is_complete, nw_error_t recv_err) {
            if (content) {
                [recvBuf appendData:(NSData *)content];
            }
            if (recv_err) {
                finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-3 userInfo:nil]);
                return;
            }
            if (is_complete) {
                NSData *sep = [@"\r\n\r\n" dataUsingEncoding:NSASCIIStringEncoding];
                NSRange r = [recvBuf rangeOfData:sep options:0 range:NSMakeRange(0, recvBuf.length)];
                if (r.location == NSNotFound) {
                    finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-4 userInfo:nil]);
                    return;
                }
                NSString *hdrStr = [[NSString alloc] initWithData:[recvBuf subdataWithRange:NSMakeRange(0, r.location)] encoding:NSASCIIStringEncoding];
                NSData *body = [recvBuf subdataWithRange:NSMakeRange(NSMaxRange(r), recvBuf.length - NSMaxRange(r))];
                NSString *statusLine = [hdrStr componentsSeparatedByString:@"\r\n"].firstObject ?: @"";
                if (![statusLine hasPrefix:@"HTTP/"] || ![statusLine containsString:@" 200"]) {
                    finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-5 userInfo:nil]);
                    return;
                }
                if ([hdrStr.lowercaseString containsString:@"transfer-encoding: chunked"]) {
                    body = ti_decodeChunkedHTTPBody(body);
                }
                NSString *bodyPreview = [[NSString alloc] initWithData:[body subdataWithRange:NSMakeRange(0, MIN(body.length, (NSUInteger)64))] encoding:NSUTF8StringEncoding];
                if (![bodyPreview containsString:@"#EXTM3U"]) {
                    finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-6 userInfo:nil]);
                    return;
                }
                finishOnce(body, nil);
                return;
            }
            void (^nextLoop)(void) = weakReadLoop;
            if (!finished && nextLoop) nextLoop();
        });
    };
    weakReadLoop = readLoop;

    nw_connection_set_state_changed_handler(conn, ^(nw_connection_state_t state, nw_error_t error) {
        if (state == nw_connection_state_ready) {
            dispatch_data_t ddata = dispatch_data_create(reqData.bytes, reqData.length, q, DISPATCH_DATA_DESTRUCTOR_DEFAULT);
            nw_connection_send(conn, ddata, NW_CONNECTION_DEFAULT_MESSAGE_CONTEXT, true, ^(nw_error_t send_err) {
                if (send_err) {
                    finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-7 userInfo:nil]);
                } else {
                    readLoop();
                }
            });
        } else if (state == nw_connection_state_failed) {
            finishOnce(nil, [NSError errorWithDomain:@"TWImmortal" code:-8 userInfo:nil]);
        }
    });

    nw_connection_start(conn);
}

static BOOL ti_isValidManifest(NSData *data) {
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    text = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [text isEqualToString:@"#EXTM3U"] || [text hasPrefix:@"#EXTM3U\n"] || [text hasPrefix:@"#EXTM3U\r\n"];
}

static BOOL ti_manifestHasAdMarkers(NSData *data) {
    if (!data.length) return NO;
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text.length) return NO;
    return [text containsString:@"#EXT-X-DATERANGE:ID=\"stitched-ad-"] ||
           [text containsString:@"twitch-stitched-ad"] ||
           [text containsString:@"X-TV-TWITCH-AD"] ||
           [text containsString:@"stitched-ad"] ||
           [text containsString:@"stitched"] ||
           [text containsString:@"twitch:stitched"];
}

static BOOL ti_isAdExtInfLine(NSString *trimmed) {
    NSRange comma = [trimmed rangeOfString:@","];
    if (comma.location == NSNotFound || comma.location + 1 >= trimmed.length) return NO;
    NSString *title = [[trimmed substringFromIndex:comma.location + 1] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    if (!title.length || [title isEqualToString:@"live"]) return NO;
    NSString *low = title.lowercaseString;
    return [low containsString:@"amazon"] ||
           [low containsString:@"stitched"] ||
           [low containsString:@"|"] ||
           [low hasPrefix:@"ad"];
}

static NSString *ti_resolveMediaURI(NSString *trimmedURI, NSURL *baseURL) {
    if (!trimmedURI.length || !baseURL) return trimmedURI;
    if ([trimmedURI hasPrefix:@"https://"] || [trimmedURI hasPrefix:@"http://"]) return trimmedURI;
    NSURL *resolved = [NSURL URLWithString:trimmedURI relativeToURL:baseURL];
    return resolved.absoluteString ?: trimmedURI;
}

static NSData *ti_stripAdSegmentsFromManifest(NSData *data, NSURL *baseURL) {
    if (!data.length) return data;
    BOOL stripAds = [TWImmortalSettings boolForKey:kTIStripAdSegments defaultValue:YES];
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text.length) return data;

    NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<NSString *> *outLines = [NSMutableArray arrayWithCapacity:lines.count];
    NSMutableArray<NSString *> *pendingMeta = [NSMutableArray array];
    BOOL inStitchedRange = NO;
    BOOL pendingAdExtInf = NO;
    NSUInteger keptSegments = 0;
    NSUInteger strippedSegments = 0;
    BOOL rewroteRelativeURI = NO;

    for (NSUInteger i = 0; i < lines.count; i++) {
        NSString *line = lines[i];
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (!trimmed.length) continue;

        if ([trimmed hasPrefix:@"#EXT-X-DATERANGE:"]) {
            BOOL isAdRange = [trimmed containsString:@"stitched-ad"] ||
                             [trimmed containsString:@"twitch-stitched-ad"] ||
                             [trimmed containsString:@"X-TV-TWITCH-AD"];
            if (stripAds && isAdRange) {
                inStitchedRange = YES;
                continue;
            }
            [outLines addObject:line];
            continue;
        }

        if ([trimmed hasPrefix:@"#EXT-X-DISCONTINUITY"]) {
            inStitchedRange = NO;
            pendingAdExtInf = NO;
            [pendingMeta removeAllObjects];
            [outLines addObject:line];
            continue;
        }

        if (stripAds && ([trimmed hasPrefix:@"#EXT-X-TWITCH-PREVIEW"] || [trimmed containsString:@"twitch-stitched-ad"])) {
            inStitchedRange = YES;
            continue;
        }

        if ([trimmed hasPrefix:@"#EXT-X-PROGRAM-DATE-TIME:"]) {
            [pendingMeta addObject:line];
            continue;
        }

        if ([trimmed hasPrefix:@"#EXTINF:"]) {
            pendingAdExtInf = stripAds && ti_isAdExtInfLine(trimmed);
            if ([trimmed containsString:@",live"]) {
                inStitchedRange = NO;
                pendingAdExtInf = NO;
            }
            [pendingMeta addObject:line];
            continue;
        }

        if (![trimmed hasPrefix:@"#"]) {
            BOOL isAdURI = stripAds && (pendingAdExtInf || inStitchedRange ||
                                        [trimmed containsString:@"stitched-ad"] ||
                                        [trimmed containsString:@"/ad/"]);
            if (isAdURI) {
                strippedSegments++;
                [pendingMeta removeAllObjects];
                pendingAdExtInf = NO;
                continue;
            }
            [outLines addObjectsFromArray:pendingMeta];
            [pendingMeta removeAllObjects];
            pendingAdExtInf = NO;

            NSString *resolved = ti_resolveMediaURI(trimmed, baseURL);
            if (![resolved isEqualToString:trimmed]) rewroteRelativeURI = YES;
            [outLines addObject:resolved];
            keptSegments++;
            continue;
        }

        if (pendingMeta.count > 0) {
            [outLines addObjectsFromArray:pendingMeta];
            [pendingMeta removeAllObjects];
        }
        [outLines addObject:line];
    }

    if (pendingMeta.count > 0) {
        [outLines addObjectsFromArray:pendingMeta];
    }

    // Never return an empty media playlist during a full-window ad break; fall back safely
    if (strippedSegments > 0 && keptSegments == 0) {
        if (!baseURL) return data;
        // Resolve relative URIs only without dropping segments
        NSMutableArray<NSString *> *safeLines = [NSMutableArray arrayWithCapacity:lines.count];
        BOOL changed = NO;
        for (NSString *line in lines) {
            NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (trimmed.length > 0 && ![trimmed hasPrefix:@"#"]) {
                NSString *resolved = ti_resolveMediaURI(trimmed, baseURL);
                if (![resolved isEqualToString:trimmed]) changed = YES;
                [safeLines addObject:resolved];
            } else if (trimmed.length > 0) {
                [safeLines addObject:line];
            }
        }
        if (!changed) return data;
        NSData *safeData = [[[safeLines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
        return safeData.length ? safeData : data;
    }

    if (strippedSegments == 0 && !rewroteRelativeURI) {
        return data;
    }
    if (strippedSegments > 0) {
        ti_log(@"[AdStrip] Stripped %lu ad segment(s), kept %lu live segment(s)", (unsigned long)strippedSegments, (unsigned long)keptSegments);
    }
    NSString *resultStr = [[outLines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"];
    NSData *resultData = [resultStr dataUsingEncoding:NSUTF8StringEncoding];
    return resultData.length > 0 ? resultData : data;
}

static NSData *ti_rewriteMasterPlaylistForMediaInterception(NSData *data) {
    if (!data.length || ![TWImmortalSettings boolForKey:kTIStripAdSegments defaultValue:YES]) {
        return data;
    }
    NSString *text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!text.length || ![text containsString:@"#EXT-X-STREAM-INF:"]) {
        return data;
    }
    NSArray<NSString *> *lines = [text componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    NSMutableArray<NSString *> *outLines = [NSMutableArray arrayWithCapacity:lines.count];
    BOOL changed = NO;
    for (NSString *line in lines) {
        NSString *trimmed = [line stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([trimmed hasPrefix:@"https://"] && [trimmed containsString:@".m3u8"]) {
            [outLines addObject:[@"ti-stream-media://" stringByAppendingString:[trimmed substringFromIndex:8]]];
            changed = YES;
        } else {
            [outLines addObject:line];
        }
    }
    if (!changed) return data;
    NSData *outData = [[[outLines componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    return outData.length ? outData : data;
}

static void ti_respondWithPlaylistData(AVAssetResourceLoadingRequest *loadingRequest, NSData *playlistData) {
    if (loadingRequest.contentInformationRequest) {
        loadingRequest.contentInformationRequest.contentType = @"com.apple.mpegurl";
        loadingRequest.contentInformationRequest.byteRangeAccessSupported = NO;
        loadingRequest.contentInformationRequest.contentLength = (long long)playlistData.length;
    }
    [loadingRequest.dataRequest respondWithData:playlistData];
    [loadingRequest finishLoading];
}

static void ti_finishMasterManifest(AVAssetResourceLoadingRequest *loadingRequest, NSData *rawData) {
    NSData *filtered = ti_filterAudioOnlyManifest(rawData);
    NSData *rewritten = ti_rewriteMasterPlaylistForMediaInterception(filtered);
    ti_respondWithPlaylistData(loadingRequest, rewritten);
}

static NSError *ti_manifestError(NSData *data, NSURLResponse *response, NSError *error) {
    if (error) return error;
    NSInteger status = [response isKindOfClass:[NSHTTPURLResponse class]] ? ((NSHTTPURLResponse *)response).statusCode : 0;
    if (status >= 200 && status < 300 && ti_isValidManifest(data)) return nil;
    return [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorBadServerResponse
                          userInfo:@{NSLocalizedDescriptionKey: @"The stream server returned an invalid playlist."}];
}

@implementation TIAssetResourceLoaderDelegate

- (BOOL)resourceLoader:(AVAssetResourceLoader *)resourceLoader shouldWaitForLoadingOfRequestedResource:(AVAssetResourceLoadingRequest *)loadingRequest {
    NSURL *URL = loadingRequest.request.URL;
    if ([URL.scheme isEqualToString:@"ti-stream-media"]) {
        NSURLComponents *components = [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:YES];
        components.scheme = @"https";
        NSURL *httpsURL = components.URL;
        if (!httpsURL) return NO;
        NSMutableURLRequest *mediaReq = loadingRequest.request.mutableCopy;
        mediaReq.URL = httpsURL;
        NSURLSession *directSession = [NSURLSession sharedSession];
        [[directSession dataTaskWithRequest:mediaReq completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            error = ti_manifestError(data, response, error);
            if (error) {
                [loadingRequest finishLoadingWithError:error];
            } else {
                NSData *clean = ti_stripAdSegmentsFromManifest(data, httpsURL);
                ti_respondWithPlaylistData(loadingRequest, clean);
            }
        }] resume];
        return YES;
    }

    if (![URL.scheme isEqualToString:@"ti-stream"]) {
        return NO;
    }
    
    NSURLComponents *components = [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:YES];
    components.scheme = @"https";
    NSMutableURLRequest *request = loadingRequest.request.mutableCopy;
    request.URL = components.URL;
    
    BOOL hasControlD = [TWImmortalSettings boolForKey:kTIUseControlD defaultValue:NO] && [TWImmortalSettings effectiveControlDURLs].count > 0;
    BOOL hasHTTPProxy = [TWImmortalSettings effectiveProxyAddresses].count > 0;
    
    if (!hasControlD && !hasHTTPProxy) {
        NSURLSession *directSession = [NSURLSession sharedSession];
        [[directSession dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            error = ti_manifestError(data, response, error);
            if (error) {
                [loadingRequest finishLoadingWithError:error];
            } else {
                ti_finishMasterManifest(loadingRequest, data);
            }
        }] resume];
        return YES;
    }

    void (^runHTTPProxyAndDirectFallback)(void) = ^{
        NSArray<NSString *> *proxyList = [TWImmortalSettings effectiveProxyAddresses];
        if (proxyList.count == 0) {
            NSURLSession *directSession = [NSURLSession sharedSession];
            [[directSession dataTaskWithRequest:request completionHandler:^(NSData *fData, NSURLResponse *fRes, NSError *fErr) {
                fErr = ti_manifestError(fData, fRes, fErr);
                if (fErr) {
                    [loadingRequest finishLoadingWithError:fErr];
                } else {
                    ti_finishMasterManifest(loadingRequest, fData);
                }
            }] resume];
            return;
        }

        // Try proxy endpoints in order
        __block NSUInteger proxyIdx = 0;
        void (^__block tryNextProxy)(void);
        void (^tryNextProxyBlock)(void) = ^{
            if (proxyIdx >= proxyList.count) {
                // Break the recursive block's self-retain cycle before direct fallback.
                tryNextProxy = nil;
                // All proxies exhausted, direct fallback
                NSURLSession *directSession = [NSURLSession sharedSession];
                [[directSession dataTaskWithRequest:request completionHandler:^(NSData *fData, NSURLResponse *fRes, NSError *fErr) {
                    fErr = ti_manifestError(fData, fRes, fErr);
                    if (fErr) {
                        [loadingRequest finishLoadingWithError:fErr];
                    } else {
                        ti_finishMasterManifest(loadingRequest, fData);
                    }
                }] resume];
                return;
            }

            NSString *pAddr = proxyList[proxyIdx++];
            NSDictionary *info = TIParseProxyAddress(pAddr);
            if (!info) {
                tryNextProxy();
                return;
            }

            NSURLSessionConfiguration *config = [NSURLSessionConfiguration ephemeralSessionConfiguration];
            config.timeoutIntervalForRequest = 6.0;
            config.timeoutIntervalForResource = 10.0;
            config.connectionProxyDictionary = @{
                @"HTTPEnable" : @YES,
                @"HTTPProxy" : info[@"host"],
                @"HTTPPort" : info[@"port"],
                @"HTTPSEnable" : @YES,
                @"HTTPSProxy" : info[@"host"],
                @"HTTPSPort" : info[@"port"]
            };

            TIProxyAuthDelegate *authDelegate = nil;
            NSString *user = info[@"user"];
            NSString *pass = info[@"pass"];
            if (user.length > 0) {
                authDelegate = [[TIProxyAuthDelegate alloc] init];
                authDelegate.username = user;
                authDelegate.password = pass ?: @"";
                // Proxy credentials are supplied only in the proxy authentication challenge,
                // never as a general session header that could reach the origin server.
            }

            NSURLSession *session = [NSURLSession sessionWithConfiguration:config delegate:authDelegate delegateQueue:nil];
            [[session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
                [session finishTasksAndInvalidate];
                if (!ti_manifestError(data, response, error)) {
                    // A successful endpoint ends the retry chain and releases its recursive block.
                    tryNextProxy = nil;
                    ti_finishMasterManifest(loadingRequest, data);
                } else {
                    tryNextProxy();
                }
            }] resume];
        };
        tryNextProxy = tryNextProxyBlock;
        tryNextProxy();
    };

    if ([TWImmortalSettings boolForKey:kTIUseControlD defaultValue:NO]) {
        NSArray<NSString *> *dohURLs = [TWImmortalSettings effectiveControlDURLs];
        if (dohURLs.count > 0) {
            BOOL allowRacing = [TWImmortalSettings boolForKey:kTIControlDRacing defaultValue:YES] && dohURLs.count > 1;

            if (!allowRacing || dohURLs.count == 1) {
                // Single endpoint or sequential fallback across configured Control D endpoints
                __block NSUInteger dohIdx = 0;
                void (^__block tryNextControlD)(void);
                void (^tryNextControlDBlock)(void) = ^{
                    if (dohIdx >= dohURLs.count) {
                        tryNextControlD = nil;
                        ti_log(@"[ControlD] All %lu endpoint(s) failed, falling back to HTTP proxy", (unsigned long)dohURLs.count);
                        runHTTPProxyAndDirectFallback();
                        return;
                    }
                    NSString *dohURL = dohURLs[dohIdx++];
                    ti_resolveHostViaControlD(request.URL.host, dohURL, ^(NSString *ipv4) {
                        if (ipv4.length) {
                            ti_fetchHTTPSViaIP(request, ipv4, ^(NSData *data, NSError *err) {
                                if (!err && ti_isValidManifest(data)) {
                                    tryNextControlD = nil;
                                    ti_log(@"[ControlD] Served manifest via %@", ipv4);
                                    ti_finishMasterManifest(loadingRequest, data);
                                } else {
                                    ti_log(@"[ControlD] Fetch failed via %@, trying next endpoint", ipv4);
                                    tryNextControlD();
                                }
                            });
                        } else {
                            ti_log(@"[ControlD] DoH resolve failed for %@, trying next endpoint", dohURL);
                            tryNextControlD();
                        }
                    });
                };
                tryNextControlD = tryNextControlDBlock;
                tryNextControlD();
                return YES;
            }

            // Multi-endpoint race for an ad-free stream
            __block BOOL resolvedAny = NO;
            __block NSUInteger remaining = dohURLs.count;
            __block NSData *firstCleanManifest = nil;
            __block NSData *firstAnyManifest = nil;

            void (^evaluateCompletion)(void) = ^{
                if (firstCleanManifest) {
                    ti_log(@"[ControlD-Race] Winner: Clean ad-free manifest found");
                    ti_finishMasterManifest(loadingRequest, firstCleanManifest);
                } else if (firstAnyManifest) {
                    ti_log(@"[ControlD-Race] Serving fastest fallback manifest");
                    ti_finishMasterManifest(loadingRequest, firstAnyManifest);
                } else {
                    ti_log(@"[ControlD-Race] All endpoints failed; falling back to HTTP proxy");
                    runHTTPProxyAndDirectFallback();
                }
            };

            for (NSString *dohURL in dohURLs) {
                ti_resolveHostViaControlD(request.URL.host, dohURL, ^(NSString *ipv4) {
                    if (ipv4.length) {
                        ti_fetchHTTPSViaIP(request, ipv4, ^(NSData *data, NSError *err) {
                            @synchronized (loadingRequest) {
                                remaining--;
                                if (!err && ti_isValidManifest(data)) {
                                    BOOL hasAds = ti_manifestHasAdMarkers(data);
                                    if (!hasAds && !firstCleanManifest) {
                                        firstCleanManifest = data;
                                        if (!resolvedAny) {
                                            resolvedAny = YES;
                                            evaluateCompletion();
                                            return;
                                        }
                                    } else if (!firstAnyManifest) {
                                        firstAnyManifest = data;
                                    }
                                }
                                if (remaining == 0 && !resolvedAny) {
                                    resolvedAny = YES;
                                    evaluateCompletion();
                                }
                            }
                        });
                    } else {
                        @synchronized (loadingRequest) {
                            remaining--;
                            if (remaining == 0 && !resolvedAny) {
                                resolvedAny = YES;
                                evaluateCompletion();
                            }
                        }
                    }
                });
            }
            return YES;
        }
    }

    runHTTPProxyAndDirectFallback();
    return YES;
}

@end

static TIAssetResourceLoaderDelegate *tiResourceLoaderDelegate = nil;

// ─── Stream Manifest Ad-Block Proxy Hook ─────────────────────────────────────

%hook AVURLAsset

- (instancetype)initWithURL:(NSURL *)URL options:(NSDictionary<NSString *, id> *)options {
    NSString *urlStr = URL.absoluteString;
    BOOL audioOnlyEnabled = [TWImmortalSettings boolForKey:kTIAudioOnlyMode defaultValue:NO];
    BOOL stripAdsEnabled = [TWImmortalSettings boolForKey:kTIStripAdSegments defaultValue:YES];
    BOOL hasControlD = [TWImmortalSettings boolForKey:kTIUseControlD defaultValue:NO] && [TWImmortalSettings effectiveControlDURLs].count > 0;
    BOOL hasHTTPProxy = [TWImmortalSettings effectiveProxyAddresses].count > 0;
    BOOL hasProxyRoute = hasControlD || hasHTTPProxy;
    
    if ((hasProxyRoute || audioOnlyEnabled || stripAdsEnabled) && [urlStr containsString:@".m3u8"] && [urlStr containsString:@"usher.ttvnw.net"]) {
        NSURLComponents *comps = [NSURLComponents componentsWithURL:URL resolvingAgainstBaseURL:NO];
        comps.scheme = @"ti-stream";
        URL = comps.URL;
        
        self = %orig(URL, options);
        if (self) {
            static dispatch_once_t onceToken;
            dispatch_once(&onceToken, ^{
                tiResourceLoaderDelegate = [[TIAssetResourceLoaderDelegate alloc] init];
            });
            [self.resourceLoader setDelegate:tiResourceLoaderDelegate queue:dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0)];
        }
        return self;
    }
    return %orig;
}

%end

// ─── Update Nag & Version Deprecation Suppression ───────────────────────────

%hook TWAppUpdatePrompt

+ (void)startMonitoringSavantSettingsToShowPromptIfNeeded {
    if ([TWImmortalSettings boolForKey:kTIBlockUpdateNag defaultValue:YES]) {
        return;
    }
    %orig;
}

+ (void)presentAppUpdatePromptIfAppropriate {
    if ([TWImmortalSettings boolForKey:kTIBlockUpdateNag defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

%hook AppUpdatePromptViewController

- (void)viewDidLoad {
    if ([TWImmortalSettings boolForKey:kTIBlockUpdateNag defaultValue:YES]) {
        [self dismissViewControllerAnimated:NO completion:nil];
        return;
    }
    %orig;
}

%end

%hook _TtC6Twitch29AppUpdatePromptViewController

- (void)viewDidLoad {
    if ([TWImmortalSettings boolForKey:kTIBlockUpdateNag defaultValue:YES]) {
        [self dismissViewControllerAnimated:NO completion:nil];
        return;
    }
    %orig;
}

%end

// ─── Feed Ads & Headliners ───────────────────────────────────────────────────

%hook _TtC6Twitch27HeadlinerFollowingAdManager

+ (instancetype)shared {
    BOOL feedAds = [TWImmortalSettings boolForKey:kTIFeedAds defaultValue:YES];
    
    _TtC6Twitch27HeadlinerFollowingAdManager *shared = %orig;
    if (feedAds && shared) {
        Ivar ivar = class_getInstanceVariable(object_getClass(shared), "displayAdStateManager");
        if (ivar) {
            object_setIvar(shared, ivar, nil);
        }
    }
    return shared;
}

%end

// ─── Client VAST Video Ads ───────────────────────────────────────────────────

%hook VASTAdController

- (void)playAd:(id)arg1 {
    if ([TWImmortalSettings boolForKey:kTIClientAds defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

%hook VASTAdExecutor

- (void)executeAd:(id)arg1 {
    if ([TWImmortalSettings boolForKey:kTIClientAds defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

// ─── Picture-in-Picture (Enabled by Default with Quick Toggle) ───────────────

%hook AVPictureInPictureController

- (BOOL)canStartPictureInPictureAutomaticallyFromInline {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        return NO;
    }
    return %orig;
}

- (void)setCanStartPictureInPictureAutomaticallyFromInline:(BOOL)val {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        %orig(NO);
        return;
    }
    %orig(val);
}

- (void)startPictureInPicture {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        TI_LOG("Prevented automatic/manual Picture-in-Picture (PiP toggle is OFF)");
        return;
    }
    %orig;
}

+ (BOOL)isPictureInPictureSupported {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        return NO;
    }
    return %orig;
}

- (BOOL)isPictureInPicturePossible {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        return NO;
    }
    return %orig;
}

%end

// ─── Feed Watch Time Overlay ─────────────────────────────────────────────────

%hook _TtC6Twitch33EvolveFeedMaxWatchtimeOverlayView

- (void)didMoveToSuperview {
    if ([TWImmortalSettings boolForKey:kTIDisableWatchLimit defaultValue:YES]) {
        
        return;
    }
    %orig;
}

%end

// ─── Short-Form Videos, Stories, Reels & Clips Suppression ───────────────────

static BOOL ti_sectionHasTag(UIViewController *vc, NSInteger section, uint8_t targetTag) {
    if (!vc || section < 0) return NO;
    @try {
        Ivar iv = class_getInstanceVariable([vc class], "sections");
        if (iv) {
            uintptr_t base = (uintptr_t)(__bridge void *)vc;
            uintptr_t buf = *(uintptr_t *)(base + ivar_getOffset(iv));
            if (buf) {
                uintptr_t count = *(uintptr_t *)(buf + 16);
                if ((uintptr_t)section < count) {
                    uint8_t *elems = (uint8_t *)(buf + 32);
                    if (elems[section * 8] == targetTag) return YES;
                }
            }
        }
    } @catch (id ex) {}
    return NO;
}

static BOOL ti_isStoriesSection(UIViewController *vc, NSInteger section) {
    if (!vc) return NO;
    if (ti_sectionHasTag(vc, section, 8)) return YES;
    if (section == 0) {
        for (UIViewController *child in vc.childViewControllers) {
            if ([NSStringFromClass(child.class) containsString:@"Story"]) return YES;
        }
    }
    return NO;
}

static BOOL ti_isClipsSection(UIViewController *vc, NSInteger section) {
    if (!vc) return NO;
    if (ti_sectionHasTag(vc, section, 3)) return YES;
    for (UIViewController *child in vc.childViewControllers) {
        if ([NSStringFromClass(child.class) containsString:@"FeaturedClips"]) {
            if (section == 2) return YES;
        }
    }
    return NO;
}

static char ti_clutterSectionsKey;
static char ti_hiddenByClutterKey;

static NSMutableIndexSet *ti_clutterSectionsForVC(id vc) {
    NSMutableIndexSet *set = objc_getAssociatedObject(vc, &ti_clutterSectionsKey);
    if (!set) {
        set = [NSMutableIndexSet indexSet];
        objc_setAssociatedObject(vc, &ti_clutterSectionsKey, set, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return set;
}

static void ti_collectLabelsText(UIView *v, NSMutableString *out) {
    if (!v) return;
    if ([v isKindOfClass:[UILabel class]]) {
        NSString *t = ((UILabel *)v).text;
        if (t.length) [out appendFormat:@"%@ ", t];
    }
    for (UIView *sub in v.subviews) {
        ti_collectLabelsText(sub, out);
    }
}

%hook _TtC6Twitch23FollowingViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO] ||
        [TWImmortalSettings boolForKey:kTIHideStoriesDescriptions defaultValue:NO]) {
        [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"StoryCreatorHomeCallout_Dismissed"];
    }
}

- (NSInteger)collectionView:(UICollectionView *)collectionView numberOfItemsInSection:(NSInteger)section {
    BOOL hideStories = [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO];
    BOOL hideClips = [TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO];
    
    if (hideStories && ti_isStoriesSection((UIViewController *)self, section)) {
        return 0;
    }
    if (hideClips && ti_isClipsSection((UIViewController *)self, section)) {
        return 0;
    }
    return %orig(collectionView, section);
}

- (UICollectionReusableView *)collectionView:(UICollectionView *)collectionView viewForSupplementaryElementOfKind:(NSString *)kind atIndexPath:(NSIndexPath *)indexPath {
    UICollectionReusableView *view = %orig;
    if (view && [objc_getAssociatedObject(view, &ti_hiddenByClutterKey) boolValue]) {
        view.hidden = NO;
        view.alpha = 1.0;
        objc_setAssociatedObject(view, &ti_hiddenByClutterKey, nil, OBJC_ASSOCIATION_ASSIGN);
    }
    if ([TWImmortalSettings boolForKey:kTIHideFollowingClutter defaultValue:NO] && view) {
        NSMutableString *txt = [NSMutableString string];
        ti_collectLabelsText(view, txt);
        NSString *low = txt.lowercaseString;
        BOOL isClutter = ([low containsString:@"recommended"] || [low containsString:@"offline"]) &&
                         ![low containsString:@"followed"] && ![low containsString:@"live"];
        if (isClutter) {
            NSMutableIndexSet *set = ti_clutterSectionsForVC(self);
            BOOL newlyAdded = ![set containsIndex:indexPath.section];
            [set addIndex:indexPath.section];
            view.hidden = YES;
            view.alpha = 0.0;
            objc_setAssociatedObject(view, &ti_hiddenByClutterKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (newlyAdded) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    [collectionView.collectionViewLayout invalidateLayout];
                });
            }
        }
    }
    return view;
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    BOOL hideStories = [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO];
    BOOL hideClips = [TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO];
    BOOL hideClutter = [TWImmortalSettings boolForKey:kTIHideFollowingClutter defaultValue:NO];
    
    if (hideStories && ti_isStoriesSection((UIViewController *)self, indexPath.section)) {
        CGFloat w = collectionView.bounds.size.width ?: 390.0;
        return CGSizeMake(w, 0.01);
    }
    if (hideClips && ti_isClipsSection((UIViewController *)self, indexPath.section)) {
        CGFloat w = collectionView.bounds.size.width ?: 390.0;
        return CGSizeMake(w, 0.01);
    }
    if (hideClutter && [ti_clutterSectionsForVC(self) containsIndex:indexPath.section]) {
        CGFloat w = collectionView.bounds.size.width ?: 390.0;
        return CGSizeMake(w, 0.01);
    }
    return %orig(collectionView, collectionViewLayout, indexPath);
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout referenceSizeForHeaderInSection:(NSInteger)section {
    BOOL hideStories = [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO];
    BOOL hideClips = [TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO];
    BOOL hideClutter = [TWImmortalSettings boolForKey:kTIHideFollowingClutter defaultValue:NO];
    
    if (hideStories && ti_isStoriesSection((UIViewController *)self, section)) {
        return CGSizeZero;
    }
    if (hideClips && ti_isClipsSection((UIViewController *)self, section)) {
        return CGSizeZero;
    }
    if (hideClutter && [ti_clutterSectionsForVC(self) containsIndex:section]) {
        return CGSizeZero;
    }
    return %orig(collectionView, collectionViewLayout, section);
}

- (UIEdgeInsets)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout insetForSectionAtIndex:(NSInteger)section {
    BOOL hideStories = [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO];
    BOOL hideClips = [TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO];
    BOOL hideClutter = [TWImmortalSettings boolForKey:kTIHideFollowingClutter defaultValue:NO];
    
    if ((hideStories && ti_isStoriesSection((UIViewController *)self, section)) ||
        (hideClips && ti_isClipsSection((UIViewController *)self, section)) ||
        (hideClutter && [ti_clutterSectionsForVC(self) containsIndex:section])) {
        return UIEdgeInsetsZero;
    }
    return %orig(collectionView, collectionViewLayout, section);
}

- (UICollectionViewCell *)collectionView:(UICollectionView *)collectionView cellForItemAtIndexPath:(NSIndexPath *)indexPath {
    UICollectionViewCell *cell = %orig(collectionView, indexPath);
    if (cell && [objc_getAssociatedObject(cell, &ti_hiddenByClutterKey) boolValue]) {
        cell.hidden = NO;
        cell.alpha = 1.0;
        objc_setAssociatedObject(cell, &ti_hiddenByClutterKey, nil, OBJC_ASSOCIATION_ASSIGN);
    }
    BOOL hideStories = [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO];
    BOOL hideClips = [TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO];
    BOOL hideClutter = [TWImmortalSettings boolForKey:kTIHideFollowingClutter defaultValue:NO];
    
    if (hideClutter && [ti_clutterSectionsForVC(self) containsIndex:indexPath.section]) {
        cell.hidden = YES;
        cell.alpha = 0.0;
        objc_setAssociatedObject(cell, &ti_hiddenByClutterKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return cell;
    }
    
    if (cell && [NSStringFromClass(cell.class) containsString:@"ContainerCollectionViewCell"]) {
        for (UIView *sub in cell.contentView.subviews) {
            NSString *desc = sub.description;
            if (hideStories && ([desc containsString:@"Story"] || [desc containsString:@"Stories"])) {
                cell.hidden = YES;
                sub.hidden = YES;
                objc_setAssociatedObject(cell, &ti_hiddenByClutterKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                break;
            }
            if (hideClips && ([desc containsString:@"Clip"] || [desc containsString:@"FeaturedClips"])) {
                cell.hidden = YES;
                sub.hidden = YES;
                objc_setAssociatedObject(cell, &ti_hiddenByClutterKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                break;
            }
        }
    }
    return cell;
}

%end

// ─── Stories View Controllers & Tray ─────────────────────────────────────────

%hook _TtC6Twitch29StoryViewerListViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

%end

%hook _TtC6Twitch23StoryListViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

%end

// ─── Stories Front-Page Banners, Descriptions & Callouts ────────────────────

%hook StoryCreatorHomeCalloutView

- (void)didMoveToSuperview {
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO] ||
        [TWImmortalSettings boolForKey:kTIHideStoriesDescriptions defaultValue:NO]) {
        self.hidden = YES;
        
        return;
    }
    %orig;
}

%end

%hook StoryViewerBannerView

- (void)didMoveToSuperview {
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO] ||
        [TWImmortalSettings boolForKey:kTIHideStoriesDescriptions defaultValue:NO]) {
        self.hidden = YES;
        
        return;
    }
    %orig;
}

%end

%hook StoryCreatorBannerView

- (void)didMoveToSuperview {
    if ([TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO] ||
        [TWImmortalSettings boolForKey:kTIHideStoriesDescriptions defaultValue:NO]) {
        self.hidden = YES;
        
        return;
    }
    %orig;
}

%end

// ─── Featured Clips & Profile Reels ──────────────────────────────────────────

%hook _TtC6Twitch30FeaturedClipsProfileExperiment

+ (BOOL)isEnabled {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        return NO;
    }
    return %orig;
}

%end

%hook _TtC6Twitch37FeaturedClipsCollectionViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        return CGSizeZero;
    }
    return %orig(collectionView, collectionViewLayout, indexPath);
}

%end

%hook _TtC6Twitch29ClipsCollectionViewController

- (CGSize)collectionView:(UICollectionView *)collectionView layout:(UICollectionViewLayout *)collectionViewLayout sizeForItemAtIndexPath:(NSIndexPath *)indexPath {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        CGFloat w = collectionView.bounds.size.width ?: 390.0;
        return CGSizeMake(w, 0.01);
    }
    return %orig(collectionView, collectionViewLayout, indexPath);
}

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

%end

%hook _TtC6Twitch18ClipsFeedEmptyView

- (void)didMoveToSuperview {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.hidden = YES;
        
        return;
    }
    %orig;
}

%end

// ─── Discovery Feed (Vertical Swipeable Reels / Shorts Feed) ─────────────────

%hook _TtC6Twitch27DiscoveryFeedViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        if (self.navigationController && self.navigationController.topViewController == self && self.navigationController.viewControllers.count > 1) {
            [self.navigationController popViewControllerAnimated:NO];
            return;
        } else if (self.presentingViewController) {
            [self dismissViewControllerAnimated:NO completion:nil];
            return;
        }
    }
    %orig(animated);
}

%end

%hook _TtC6Twitch30DiscoveryFeedTabViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        if (self.navigationController && self.navigationController.topViewController == self && self.navigationController.viewControllers.count > 1) {
            [self.navigationController popViewControllerAnimated:NO];
            return;
        } else if (self.presentingViewController) {
            [self dismissViewControllerAnimated:NO completion:nil];
            return;
        }
    }
    %orig(animated);
}

%end

%hook _TtC6Twitch41DiscoveryFeedShelfContainerViewController

- (void)viewDidLoad {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClips defaultValue:NO]) {
        self.view.hidden = YES;
    }
}

%end

// ─── Background Audio Playback ───────────────────────────────────────────────

%hook AVAudioSession

- (BOOL)setCategory:(AVAudioSessionCategory)category error:(NSError **)outError {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        return %orig(AVAudioSessionCategoryPlayback, outError);
    }
    return %orig(category, outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category withOptions:(AVAudioSessionCategoryOptions)options error:(NSError **)outError {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        options &= ~AVAudioSessionCategoryOptionMixWithOthers;
        options |= (AVAudioSessionCategoryOptionAllowAirPlay | AVAudioSessionCategoryOptionAllowBluetooth);
        return %orig(AVAudioSessionCategoryPlayback, options, outError);
    }
    return %orig(category, options, outError);
}

- (BOOL)setCategory:(AVAudioSessionCategory)category mode:(AVAudioSessionMode)mode options:(AVAudioSessionCategoryOptions)options error:(NSError **)outError {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        options &= ~AVAudioSessionCategoryOptionMixWithOthers;
        options |= (AVAudioSessionCategoryOptionAllowAirPlay | AVAudioSessionCategoryOptionAllowBluetooth);
        return %orig(AVAudioSessionCategoryPlayback, mode, options, outError);
    }
    return %orig(category, mode, options, outError);
}

%end

// Ensure Twitch's native background audio playback stays active when PiP is disabled
%hook _TtC6Twitch25BackgroundPlaybackManager

- (BOOL)enableBackgroundAudio {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        return YES;
    }
    return %orig;
}

- (void)setEnableBackgroundAudio:(BOOL)enabled {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        enabled = YES;
    }
    %orig(enabled);
}

%end

%hook NSUserDefaults

- (BOOL)boolForKey:(NSString *)defaultName {
    if ([TWImmortalSettings boolForKey:kTIBackgroundAudio defaultValue:YES]) {
        if ([defaultName isEqualToString:@"enableBackgroundAudio"] ||
            [defaultName isEqualToString:@"BackgroundAudioEnabled"] ||
            [defaultName isEqualToString:@"TWBackgroundAudioEnabled"]) {
            return YES;
        }
    }
    return %orig;
}

%end

// ─── GQL Response Filtering (Leaderboard, Highlights, Drops, Points) ─────────

static NSData *ti_filterGQLResponse(NSData *data, NSURLRequest *request) {
    if (!data.length || ![request.URL.host isEqualToString:@"gql.twitch.tv"]) return data;
    
    TI_stashGQLHeaders(request);
    TI_checkPointsInResponse(data, request);
    TI_checkDropsInResponse(data, request);
    
    if (![TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO] &&
        ![TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        return data;
    }
    
    static const char needleLB[] = "ChannelLeaderboards";
    static const char needlePinned[] = "GetPinnedChat";
    static const char needleHype[] = "GetOngoingHypeTrain";
    static const char needlePred[] = "GetActivePrediction";
    static const char needlePoll[] = "GetViewablePoll";
    static const char needleGoal[] = "GetActiveGoals";
    static const char needleCommGoal[] = "CommunityChallengeGoals";
    
    BOOL isLB = (memmem(data.bytes, data.length, needleLB, sizeof(needleLB) - 1) != NULL) ||
                (request.HTTPBody && memmem(request.HTTPBody.bytes, request.HTTPBody.length, needleLB, sizeof(needleLB) - 1) != NULL);
    BOOL isHighlight = (memmem(data.bytes, data.length, needlePinned, sizeof(needlePinned) - 1) != NULL) ||
                       (memmem(data.bytes, data.length, needleHype, sizeof(needleHype) - 1) != NULL) ||
                       (memmem(data.bytes, data.length, needlePred, sizeof(needlePred) - 1) != NULL) ||
                       (memmem(data.bytes, data.length, needlePoll, sizeof(needlePoll) - 1) != NULL) ||
                       (memmem(data.bytes, data.length, needleGoal, sizeof(needleGoal) - 1) != NULL) ||
                       (memmem(data.bytes, data.length, needleCommGoal, sizeof(needleCommGoal) - 1) != NULL);
    
    if (!isLB && !isHighlight) return data;
    
    id json = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil];
    if (!json) return data;
    
    BOOL dirty = NO;
    NSArray *ops = [json isKindOfClass:NSMutableArray.class] ? json : @[json];
    for (id item in ops) {
        if (![item isKindOfClass:NSMutableDictionary.class]) continue;
        NSMutableDictionary *op = (NSMutableDictionary *)item;
        
        // Strip Leaderboards
        BOOL hideOverlays = [TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO];
        BOOL hidePolls = [TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO];
        id dataDict = op[@"data"];
        if (hideOverlays && [dataDict isKindOfClass:NSMutableDictionary.class]) {
            id user = dataDict[@"user"];
            if ([user isKindOfClass:NSMutableDictionary.class]) {
                id settings = user[@"settings"];
                if ([settings isKindOfClass:NSMutableDictionary.class]) {
                    id board = settings[@"leaderboard"];
                    if ([board isKindOfClass:NSMutableDictionary.class]) {
                        board[@"isCheerEnabled"] = @NO;
                        board[@"isSubGiftEnabled"] = @NO;
                        board[@"isClipEnabled"] = @NO;
                        dirty = YES;
                    }
                }
                id channel = user[@"channel"];
                if ([channel isKindOfClass:NSMutableDictionary.class]) {
                    id lbSet = channel[@"leaderboardSet"];
                    if ([lbSet isKindOfClass:NSMutableDictionary.class]) {
                        for (NSString *kind in @[@"bits", @"subGift", @"clip"]) {
                            id entry = lbSet[kind];
                            if ([entry isKindOfClass:NSMutableDictionary.class]) {
                                id items = entry[@"items"];
                                if ([items isKindOfClass:NSMutableDictionary.class]) {
                                    items[@"edges"] = [NSMutableArray array];
                                }
                                entry[@"myPosition"] = [NSNull null];
                                dirty = YES;
                            }
                        }
                    }
                }
            }
        }
        
        // Strip Pinned Messages, Hype Train, Predictions, Polls, Goals
        if ([op[@"data"] isKindOfClass:NSMutableDictionary.class]) {
            NSMutableDictionary *d = op[@"data"];
            id channel = d[@"channel"];
            if ([channel isKindOfClass:NSMutableDictionary.class]) {
                NSMutableDictionary *ch = channel;
                if (hideOverlays && ch[@"hypeTrain"]) { ch[@"hypeTrain"] = [NSNull null]; dirty = YES; }
                if (hidePolls) {
                    if (ch[@"pinnedChat"]) { ch[@"pinnedChat"] = [NSNull null]; dirty = YES; }
                    if (ch[@"activePrediction"]) { ch[@"activePrediction"] = [NSNull null]; dirty = YES; }
                    if (ch[@"poll"]) { ch[@"poll"] = [NSNull null]; dirty = YES; }
                    if (ch[@"creatorGoals"]) { ch[@"creatorGoals"] = [NSNull null]; dirty = YES; }
                    if (ch[@"communityChallengeGoals"]) { ch[@"communityChallengeGoals"] = [NSMutableArray array]; dirty = YES; }
                }
            }
        }
    }
    
    if (!dirty) return data;
    NSData *outData = [NSJSONSerialization dataWithJSONObject:json options:0 error:nil];
    return outData ?: data;
}

// ─── Native Swift GraphQL Client Hook ────────────────────────────────────────



%hook _TtC9TwitchKit18TKURLSessionClient

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask didReceiveData:(NSData *)data {
    NSURLRequest *req = dataTask.currentRequest ?: dataTask.originalRequest;
    if (req) {
        TI_stashGQLHeaders(req);
    }
    
    // Pass filtered response for overlays/drops/points
    %orig(session, dataTask, ti_filterGQLResponse(data, req));
}

%end

static char ti_apolloBufferKey;

%hook _TtC6Apollo16URLSessionClient

- (void)URLSession:(NSURLSession *)session dataTask:(NSURLSessionDataTask *)dataTask didReceiveData:(NSData *)data {
    NSURLRequest *req = dataTask.currentRequest ?: dataTask.originalRequest;
    if (req && [req.URL.host isEqualToString:@"gql.twitch.tv"] && data.length) {
        TI_stashGQLHeaders(req);
        NSMutableData *buf = objc_getAssociatedObject(dataTask, &ti_apolloBufferKey);
        if (!buf) {
            buf = [NSMutableData dataWithCapacity:data.length];
            objc_setAssociatedObject(dataTask, &ti_apolloBufferKey, buf, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (buf.length + data.length <= (2 * 1024 * 1024)) {
            [buf appendData:data];
        }
    }
    %orig;
}

- (void)URLSession:(NSURLSession *)session task:(NSURLSessionTask *)task didCompleteWithError:(NSError *)error {
    NSMutableData *buf = objc_getAssociatedObject(task, &ti_apolloBufferKey);
    if (buf) {
        objc_setAssociatedObject(task, &ti_apolloBufferKey, nil, OBJC_ASSOCIATION_ASSIGN);
        if (!error && buf.length > 0) {
            NSURLRequest *req = task.currentRequest ?: task.originalRequest;
            TI_checkPointsInResponse(buf, req);
            TI_checkDropsInResponse(buf, req);
        }
    }
    %orig;
}

%end

%hook NSURLSession

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    if (request.URL) {
        TI_stashGQLHeaders(request);
    }
    return %orig(request, completionHandler);
}

%end

%hook __NSURLSessionLocal

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request {
    if (request.URL) {
        TI_stashGQLHeaders(request);
    }
    return %orig(request);
}

- (NSURLSessionDataTask *)dataTaskWithRequest:(NSURLRequest *)request completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    if (request.URL) {
        TI_stashGQLHeaders(request);
    }
    return %orig(request, completionHandler);
}

%end

// ─── WebSocket Frame Interception (PubSub, Drops, Points) ───────────

static NSString *ti_filterAndRewriteFrame(NSString *string) {
    if (!string.length) return string;
    
    TI_checkPointsInFrame(string);
    TI_checkDropsInFrame(string);
    
    if ([string containsString:@"\"pubsub\""]) {
        if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
            if ([string rangeOfString:@"\"hype-train\"" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                [string rangeOfString:@"\"hype_train\"" options:NSCaseInsensitiveSearch].location != NSNotFound) {
                TI_LOG("Neutralized PubSub notification frame (HypeTrain)");
                return @"{\"type\":\"keepalive\"}";
            }
        }
        if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
            if ([string rangeOfString:@"\"poll\"" options:NSCaseInsensitiveSearch].location != NSNotFound ||
                ([string containsString:@"\"outcomes\""] && [string containsString:@"\"color\""])) {
                TI_LOG("Neutralized PubSub notification frame (Poll/Prediction)");
                return @"{\"type\":\"keepalive\"}";
            }
        }
    }
    
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        if ([string containsString:@"\"pubsub\""] || [string containsString:@"\"MESSAGE\""]) {
            if ([string containsString:@"raid_update_v2"] ||
                [string containsString:@"raid_go_v2"] ||
                [string containsString:@"raid_cancel_v2"] ||
                [string containsString:@"\"topic\":\"raid."]) {
                TI_LOG("Neutralized PubSub raid frame");
                return @"{\"type\":\"keepalive\"}";
            }
        }
    }
    
    return string;
}

static char ti_wsHandlerWrappedKey;
typedef void (^ti_wsRecvHandler)(NSURLSessionWebSocketMessage *, NSError *);

static ti_wsRecvHandler ti_wrapWSHandler(ti_wsRecvHandler h) {
    if (!h) return h;
    if (objc_getAssociatedObject(h, &ti_wsHandlerWrappedKey)) return h;
    ti_wsRecvHandler wrapped = ^(NSURLSessionWebSocketMessage *msg, NSError *err) {
        if (msg && msg.type == NSURLSessionWebSocketMessageTypeString && msg.string) {
            NSString *filtered = ti_filterAndRewriteFrame(msg.string);
            if (filtered && filtered != msg.string) {
                msg = [[NSURLSessionWebSocketMessage alloc] initWithString:filtered];
            }
        }
        h(msg, err);
    };
    objc_setAssociatedObject(wrapped, &ti_wsHandlerWrappedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return wrapped;
}

%hook NSURLSessionWebSocketTask

- (void)receiveMessageWithCompletionHandler:(void (^)(NSURLSessionWebSocketMessage *, NSError *))handler {
    %orig(ti_wrapWSHandler(handler));
}

%end

%group PrivateWS
%hook __NSURLSessionWebSocketTask

- (void)receiveMessageWithCompletionHandler:(void (^)(NSURLSessionWebSocketMessage *, NSError *))handler {
    %orig(ti_wrapWSHandler(handler));
}

%end
%end

// ─── Native TwitchKit PubSub Listener Hook (Points, Drops, Raids) ────────────

%hook TWTwitchGenericPubSubListener

- (id)initWithCoreAPI:(void *)coreAPI userId:(unsigned int)userId topic:(NSString *)topic error:(long long *)error queue:(dispatch_queue_t)queue handler:(void (^)(id))handler {
    if (handler && [topic isKindOfClass:[NSString class]]) {
        BOOL isPoints = [topic hasPrefix:@"community-points-user"];
        BOOL isDrops = [topic hasPrefix:@"user-drop-events"];
        BOOL isRaid = [topic hasPrefix:@"raid."];
        if (isPoints || isDrops || isRaid) {
            NSString *topicCopy = [topic copy];
            void (^origHandler)(id) = [handler copy];
            void (^wrapped)(id) = ^(id payload) {
                NSString *str = nil;
                if ([payload isKindOfClass:[NSString class]]) {
                    str = (NSString *)payload;
                } else if ([payload isKindOfClass:[NSData class]]) {
                    str = [[NSString alloc] initWithData:(NSData *)payload encoding:NSUTF8StringEncoding];
                }
                if (isRaid && [TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
                    TI_LOG("Blocked native PubSub raid event on topic %{public}@", topicCopy);
                    return;
                }
                if (str.length) {
                    if (isPoints) TI_checkPointsInFrame(str);
                    if (isDrops) TI_checkDropsInFrame(str);
                }
                origHandler(payload);
            };
            return %orig(coreAPI, userId, topic, error, queue, wrapped);
        }
    }
    return %orig;
}

%end

// ─── Chat Header & Extension/Plugin Buttons Removal ──────────────────────────

static char ti_toolbarZeroHeightKey;

static void ti_collapseChatToolbar(UIView *v) {
    if (!v) return;
    BOOL hide = [TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO];
    if (hide) {
        v.hidden = YES;
        v.alpha = 0.0;
        v.clipsToBounds = YES;
        for (NSLayoutConstraint *c in v.constraints) {
            if (c.firstItem == v && c.firstAttribute == NSLayoutAttributeHeight && c.secondItem == nil) {
                c.constant = 0;
            }
        }
        for (NSLayoutConstraint *c in v.superview.constraints) {
            if (c.firstItem == v && c.firstAttribute == NSLayoutAttributeHeight && c.secondItem == nil) {
                c.constant = 0;
            }
        }
        NSLayoutConstraint *hc = objc_getAssociatedObject(v, &ti_toolbarZeroHeightKey);
        if (!hc) {
            hc = [v.heightAnchor constraintEqualToConstant:0];
            hc.priority = 999;
            objc_setAssociatedObject(v, &ti_toolbarZeroHeightKey, hc, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (!hc.active) hc.active = YES;
    } else {
        NSLayoutConstraint *hc = objc_getAssociatedObject(v, &ti_toolbarZeroHeightKey);
        if (hc) {
            hc.active = NO;
            objc_setAssociatedObject(v, &ti_toolbarZeroHeightKey, nil, OBJC_ASSOCIATION_ASSIGN);
        }
    }
}

%hook _TtC6Twitch15ChatToolbarView
- (void)didMoveToSuperview {
    %orig;
    ti_collapseChatToolbar((UIView *)self);
}
- (void)didMoveToWindow {
    %orig;
    ti_collapseChatToolbar((UIView *)self);
}
- (void)layoutSubviews {
    %orig;
    ti_collapseChatToolbar((UIView *)self);
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) hidden = YES;
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) alpha = 0.0;
    %orig(alpha);
}
%end

%hook _TtC6Twitch27ChatToolbarExtensionsButton
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) hidden = YES;
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) alpha = 0.0;
    %orig(alpha);
}
%end

%hook TWChatToolbarExtensionButtonImpl
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) hidden = YES;
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatHeader defaultValue:NO]) alpha = 0.0;
    %orig(alpha);
}
%end

// ─── Native Swift Chat Header, Badges & Overlays Elimination ────────────────

%hook _TtC6Twitch11ChatInfoBar
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

static BOOL ti_isTopNavBarBadgeButton(UIView *v) {
    if (!v) return NO;
    NSString *aid = v.accessibilityIdentifier;
    if (aid && ([aid isEqualToString:@"notifications_bar_button"] || [aid isEqualToString:@"social_button"])) {
        return YES;
    }
    UIView *cur = v.superview;
    int depth = 0;
    while (cur && depth < 8) {
        if ([cur isKindOfClass:[UINavigationBar class]]) return YES;
        cur = cur.superview;
        depth++;
    }
    return NO;
}

%hook _TtC6Twitch26BadgeControllerBadgeButton
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO] && !ti_isTopNavBarBadgeButton((UIView *)self)) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO] && !ti_isTopNavBarBadgeButton((UIView *)self)) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO] && !ti_isTopNavBarBadgeButton((UIView *)self)) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO] && !ti_isTopNavBarBadgeButton((UIView *)self)) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch41CommunityChallengePercentageIndicatorView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch18TopChatCalloutView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch23TopCalloutContainerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch18PrivateCalloutView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch27PrivateCalloutContainerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch21LeaderboardBannerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch24LeaderboardWebBannerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch20LeaderboardBadgeView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch23LeaderboardUsernameView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtCC6Twitch21LeaderboardBannerView14FirstPlaceView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtCC6Twitch21LeaderboardBannerView12RunnerUpView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtCC6Twitch21LeaderboardBannerView8RankView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtCC6Twitch21LeaderboardBannerView9EmptyView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtCC6Twitch21LeaderboardBannerView9EntryView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch26HypeTrainHighlightBaseView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch21HypeTrainExpandedView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch29HypeTrainHighlightOverlayView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch37HypeTrainApproachingHighlightBaseView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch27HypeTrainStartedOverlayView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch27HypeTrainLevelUpOverlayView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch31HypeTrainAllTimeHighOverlayView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch21PinnedChatCalloutView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch22PredictionsCalloutView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHidePollsAndPinned defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch25SubscriptionBottomBarView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch21ResubStreakBannerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

%hook _TtC6Twitch18PassportBannerView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) return CGSizeZero;
    return %orig;
}
- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}
- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideChatOverlays defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}
%end

// ─── Video Player Controls: Clip Button Removal ─────────────────────────────

%hook _TtC6Twitch25TheaterPlayerControlsView

- (UIButton *)createClipsButton {
    UIButton *btn = %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClipButton defaultValue:NO]) {
        if (btn) {
            btn.hidden = YES;
            btn.alpha = 0.0;
            btn.userInteractionEnabled = NO;
        }
    }
    return btn;
}

- (void)setCreateClipsButton:(UIButton *)btn {
    if ([TWImmortalSettings boolForKey:kTIHideClipButton defaultValue:NO]) {
        if (btn) {
            btn.hidden = YES;
            btn.alpha = 0.0;
            btn.userInteractionEnabled = NO;
        }
    }
    %orig(btn);
}

- (void)layoutSubviews {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClipButton defaultValue:NO]) {
        @try {
            UIButton *btn = [(id)self valueForKey:@"createClipsButton"];
            if (btn) {
                btn.hidden = YES;
                btn.alpha = 0.0;
                btn.userInteractionEnabled = NO;
            }
        } @catch (id ex) {}
    }
}

- (void)updateControlsVisibility {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClipButton defaultValue:NO]) {
        @try {
            UIButton *btn = [(id)self valueForKey:@"createClipsButton"];
            if (btn) {
                btn.hidden = YES;
                btn.alpha = 0.0;
                btn.userInteractionEnabled = NO;
            }
        } @catch (id ex) {}
    }
}

%end

// ─── Chat Input View: Bits Button Removal ───────────────────────────────────

%hook _TtC6Twitch23ChatInputViewBitsButton

- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        UIView *v = (UIView *)self;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}

- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) return CGSizeZero;
    return %orig;
}

- (void)setHidden:(BOOL)hidden {
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        hidden = YES;
    }
    %orig(hidden);
}

- (void)setAlpha:(CGFloat)alpha {
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        alpha = 0.0;
    }
    %orig(alpha);
}

%end

%hook _TtC6Twitch13ChatInputView

- (void)layoutSubviews {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        @try {
            UIView *bits = [(id)self valueForKey:@"bitsButton"];
            if (bits) {
                bits.hidden = YES;
                bits.alpha = 0.0;
                bits.userInteractionEnabled = NO;
            }
        } @catch (id ex) {}
    }
}

%end

// ─── Channel Points Auto-Claim Hook ─────────────────────────────────────────

static char ti_lastBonusTapKey;

static void ti_tryAutoTapChannelPointsOverlay(UIView *overlayView) {
    if (![TWImmortalSettings boolForKey:kTIAutoClaimPoints defaultValue:YES]) return;
    if (!overlayView || overlayView.hidden || overlayView.alpha <= 0.05) return;

    UIView *cur = overlayView.superview;
    UIControl *btn = nil;
    for (int i = 0; i < 3 && cur; i++) {
        if ([NSStringFromClass(cur.class) isEqualToString:@"_TtC6Twitch23ChannelPointsChatButton"] &&
            [cur isKindOfClass:[UIControl class]]) {
            btn = (UIControl *)cur;
            break;
        }
        cur = cur.superview;
    }
    if (!btn || !btn.window) return;

    BOOL showsClaim = NO;
    Ivar iv = class_getInstanceVariable(btn.class, "showsClaim");
    if (iv) {
        showsClaim = *(BOOL *)((uintptr_t)(__bridge void *)btn + ivar_getOffset(iv));
    }
    BOOL isBonus = NO;
    Ivar bIv = class_getInstanceVariable(btn.class, "activeBonusOverlayView");
    if (bIv) {
        id bonusView = object_getIvar(btn, bIv);
        isBonus = (bonusView == overlayView);
    }
    if (!showsClaim && !isBonus) return;

    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *lastTap = objc_getAssociatedObject(btn, &ti_lastBonusTapKey);
    if (lastTap && (now - lastTap.doubleValue) < 3.0) return;
    objc_setAssociatedObject(btn, &ti_lastBonusTapKey, @(now), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    ti_log(@"[AutoClaim] Bonus claim detected on ChannelPointsChatButton, tapping now!");
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (btn.window) {
            [btn sendActionsForControlEvents:UIControlEventTouchUpInside];
        }
    });
}

static void ti_tryAutoTapChannelPointsButton(UIView *btnView) {
    if (![TWImmortalSettings boolForKey:kTIAutoClaimPoints defaultValue:YES]) return;
    if (!btnView || !btnView.window || btnView.hidden || btnView.alpha <= 0.05) return;

    BOOL showsClaim = NO;
    Ivar iv = class_getInstanceVariable(btnView.class, "showsClaim");
    if (iv) {
        showsClaim = *(BOOL *)((uintptr_t)(__bridge void *)btnView + ivar_getOffset(iv));
    }
    UIView *bonusView = nil;
    Ivar bIv = class_getInstanceVariable(btnView.class, "activeBonusOverlayView");
    if (bIv) {
        id obj = object_getIvar(btnView, bIv);
        if ([obj isKindOfClass:[UIView class]]) bonusView = (UIView *)obj;
    }
    BOOL bonusVisible = (bonusView && !bonusView.hidden && bonusView.alpha > 0.05);
    if (!showsClaim && !bonusVisible) return;

    NSTimeInterval now = [NSDate timeIntervalSinceReferenceDate];
    NSNumber *lastTap = objc_getAssociatedObject(btnView, &ti_lastBonusTapKey);
    if (lastTap && (now - lastTap.doubleValue) < 3.0) return;
    objc_setAssociatedObject(btnView, &ti_lastBonusTapKey, @(now), OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSUInteger targetCount = [btnView isKindOfClass:UIControl.class] ? ((UIControl *)btnView).allTargets.count : 0;
    ti_log(@"[AutoClaim] ChannelPointsChatButton showsClaim=%d bonusVisible=%d targets=%lu", showsClaim, bonusVisible, (unsigned long)targetCount);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if ([btnView isKindOfClass:[UIControl class]] && btnView.window) {
            [(UIControl *)btnView sendActionsForControlEvents:UIControlEventTouchUpInside];
        }
    });
}

%hook _TtC6Twitch23ChannelPointsChatButton

- (void)didMoveToWindow {
    %orig;
    ti_tryAutoTapChannelPointsButton((UIView *)self);
}

- (void)layoutSubviews {
    %orig;
    ti_tryAutoTapChannelPointsButton((UIView *)self);
}

- (CGSize)intrinsicContentSize {
    CGSize sz = %orig;
    ti_tryAutoTapChannelPointsButton((UIView *)self);
    return sz;
}

%end

%hook _TtCC6Twitch21ChannelPointsAnimator11OverlayView

- (void)didMoveToSuperview {
    %orig;
    ti_tryAutoTapChannelPointsOverlay((UIView *)self);
}

- (void)layoutSubviews {
    %orig;
    ti_tryAutoTapChannelPointsOverlay((UIView *)self);
}

%end

// ─── Picture-in-Picture Disabler / Toggle Hook ──────────────────────────────

%hook _TtC6Twitch30PictureInPictureViewController

- (void)startPictureInPicture {
    if (![TWImmortalSettings boolForKey:kTIEnablePiP defaultValue:YES]) {
        ti_log(@"[TWImmortal] Suppressed Twitch internal startPictureInPicture (PiP disabled)");
        return;
    }
    %orig;
}

%end

// ─── Disable Raids (Prevent Automatic Raid Redirects) ────────────────────────

%hook _TtC6Twitch25ChannelChatViewController

- (id)initWithChannelIdentity:(id)arg1 accentColor:(id)arg2 gameName:(id)arg3 screenName:(id)arg4 chatMedium:(long long)arg5 enableRaids:(BOOL)arg6 analyticsContext:(id)arg7 discoveryPath:(id)arg8 themeManager:(id)arg9 {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        arg6 = NO;
    }
    return %orig(arg1, arg2, arg3, arg4, arg5, arg6, arg7, arg8, arg9);
}

%end

%hook TWChatController

- (void)fetchChatRaidOnChannelId:(unsigned int)channelId {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        TI_LOG("Blocked fetchChatRaidOnChannelId:%u", channelId);
        return;
    }
    %orig;
}

- (void)chatManager:(id)mgr receivedClearMessagesRequestFor:(unsigned int)u clearingMessagesFrom:(unsigned int)t on:(unsigned int)ch {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

// ─── Sleep Timer & Player Tracking ──────────────────────────────────────────

static NSHashTable *ti_activePlayers = nil;
static os_unfair_lock ti_playersLock = OS_UNFAIR_LOCK_INIT;
static dispatch_source_t ti_sleepTimer = nil;
static NSTimeInterval ti_sleepEndTime = 0;
static BOOL ti_sleepScreenOffDone = NO;

static void ti_triggerSleepShutdown(NSString *reason) {
    ti_log(@"[SleepTimer] Triggering shutdown (%@)", reason ?: @"unknown");
    os_unfair_lock_lock(&ti_playersLock);
    NSArray *players = [ti_activePlayers allObjects];
    os_unfair_lock_unlock(&ti_playersLock);
    for (id p in players) {
        if ([p isKindOfClass:[AVPlayer class]]) {
            AVPlayer *player = (AVPlayer *)p;
            [player pause];
            player.rate = 0.0;
        }
    }
    [[AVAudioSession sharedInstance] setActive:NO withOptions:AVAudioSessionSetActiveOptionNotifyOthersOnDeactivation error:nil];
    if (ti_sleepTimer) {
        dispatch_source_cancel(ti_sleepTimer);
        ti_sleepTimer = nil;
    }
    ti_sleepEndTime = 0;
    UIApplication.sharedApplication.idleTimerDisabled = NO;

#ifndef TWIMMORTAL_JAILED
    if ([TWImmortalSettings boolForKey:kTISleepLockScreen defaultValue:YES] &&
        !ti_sleepScreenOffDone &&
        UIApplication.sharedApplication.applicationState == UIApplicationStateActive) {
        ti_sleepScreenOffDone = YES;
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFSTR("com.turkbro.twimmortal.lockScreenOnce"),
                                             NULL,
                                             NULL,
                                             true);
    }
#endif
}

void TI_handleStreamEndedForSleepTimer(NSString *reason) {
    if (![TWImmortalSettings boolForKey:kTISleepStopOnStreamEnd defaultValue:YES]) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        if (TI_sleepTimerRemainingSeconds() > 0 && !ti_sleepScreenOffDone) {
            ti_triggerSleepShutdown(reason);
        }
    });
}

void TI_registerActivePlayer(id player) {
    if (!player) return;
    static dispatch_once_t endObsOnce;
    dispatch_once(&endObsOnce, ^{
        [[NSNotificationCenter defaultCenter] addObserverForName:AVPlayerItemDidPlayToEndTimeNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            if (TI_sleepTimerRemainingSeconds() <= 0) return;
            AVPlayerItem *item = [note.object isKindOfClass:[AVPlayerItem class]] ? (AVPlayerItem *)note.object : nil;
            if (!item) return;
            BOOL isStreamAsset = NO;
            if ([item.asset isKindOfClass:[AVURLAsset class]]) {
                NSString *urlStr = ((AVURLAsset *)item.asset).URL.absoluteString.lowercaseString;
                if ([urlStr containsString:@"ttvnw.net"] || [urlStr hasPrefix:@"ti-stream://"]) {
                    isStreamAsset = YES;
                }
            }
            Float64 elapsed = CMTIME_IS_NUMERIC(item.currentTime) ? CMTimeGetSeconds(item.currentTime) : 0.0;
            if (isStreamAsset || elapsed >= 15.0) {
                TI_handleStreamEndedForSleepTimer(@"stream reached end");
            }
        }];
    });
    os_unfair_lock_lock(&ti_playersLock);
    if (!ti_activePlayers) {
        ti_activePlayers = [NSHashTable weakObjectsHashTable];
    }
    if (![ti_activePlayers containsObject:player]) {
        [ti_activePlayers addObject:player];
    }
    os_unfair_lock_unlock(&ti_playersLock);
}

NSInteger TI_sleepTimerRemainingSeconds(void) {
    if (ti_sleepEndTime <= 0) return 0;
    NSTimeInterval rem = ti_sleepEndTime - [NSDate timeIntervalSinceReferenceDate];
    if (rem <= 0) {
        return 0;
    }
    return (NSInteger)ceil(rem);
}

void TI_setSleepTimerMinutes(NSInteger minutes) {
    if (ti_sleepTimer) {
        dispatch_source_cancel(ti_sleepTimer);
        ti_sleepTimer = nil;
    }
    if (minutes <= 0) {
        ti_sleepEndTime = 0;
        ti_sleepScreenOffDone = NO;
        return;
    }
    ti_sleepScreenOffDone = NO;
    ti_sleepEndTime = [NSDate timeIntervalSinceReferenceDate] + (minutes * 60.0);
    ti_sleepTimer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
    dispatch_source_set_timer(ti_sleepTimer,
                              dispatch_time(DISPATCH_TIME_NOW, (int64_t)(minutes * 60 * NSEC_PER_SEC)),
                              DISPATCH_TIME_FOREVER,
                              1 * NSEC_PER_SEC);
    dispatch_source_set_event_handler(ti_sleepTimer, ^{
        ti_triggerSleepShutdown(@"timer expired");
    });
    dispatch_resume(ti_sleepTimer);
    ti_log(@"[SleepTimer] Scheduled for %ld minutes", (long)minutes);
}

%hook AVPlayer

- (void)play {
    TI_registerActivePlayer(self);
    %orig;
}

- (void)setRate:(float)rate {
    if (rate > 0.0f) {
        TI_registerActivePlayer(self);
    }
    %orig(rate);
}

%end

// ─── Audio-Only Mode Helper ─────────────────────────────────────────────────

%hook TWHLSResource

+ (id)URLWithAllowAudioOnly:(BOOL)allowAudioOnly allowSource:(BOOL)allowSource deviceMaxAVCLevel:(BOOL)level {
    if ([TWImmortalSettings boolForKey:kTIAudioOnlyMode defaultValue:NO]) {
        allowAudioOnly = YES;
    }
    return %orig(allowAudioOnly, allowSource, level);
}

+ (id)URLWithAllowAudioOnly:(BOOL)allowAudioOnly allowSource:(BOOL)allowSource maxAVCLevel:(id)level {
    if ([TWImmortalSettings boolForKey:kTIAudioOnlyMode defaultValue:NO]) {
        allowAudioOnly = YES;
    }
    return %orig(allowAudioOnly, allowSource, level);
}

%end

// ─── Block Offline Autoplay & Up-Next Recommendations ────────────────────────

%hook TWTheaterPlayerRecommendationsView

- (void)startCountdownFromBeginning {
    TI_handleStreamEndedForSleepTimer(@"offline recommendations countdown");
    if ([TWImmortalSettings boolForKey:kTIBlockOfflineAutoplay defaultValue:YES]) {
        [self stopCountdown];
        [self didTapCancel:nil];
        return;
    }
    %orig;
}

- (void)didMoveToSuperview {
    %orig;
    if (self.window && !self.hidden && self.alpha > 0.0) {
        TI_handleStreamEndedForSleepTimer(@"offline recommendations shown");
    }
    if ([TWImmortalSettings boolForKey:kTIBlockOfflineAutoplay defaultValue:YES]) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

- (void)didMoveToWindow {
    %orig;
    if (self.window && !self.hidden && self.alpha > 0.0) {
        TI_handleStreamEndedForSleepTimer(@"offline recommendations window");
    }
    if ([TWImmortalSettings boolForKey:kTIBlockOfflineAutoplay defaultValue:YES]) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

%end

%hook _TtC6Twitch18AutoplayController

- (void)shouldAutoLoadVideoContentDidChange {
    if ([TWImmortalSettings boolForKey:kTIBlockOfflineAutoplay defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

// ─── Hide Subscribe & Gift Sub Buttons ──────────────────────────────────────

static void ti_hideIvarView(id obj, const char *ivarName) {
    if (!obj) return;
    Ivar iv = class_getInstanceVariable([obj class], ivarName);
    if (!iv) return;
    id sub = object_getIvar(obj, iv);
    if ([sub isKindOfClass:[UIView class]]) {
        UIView *v = (UIView *)sub;
        v.hidden = YES;
        v.alpha = 0.0;
    }
}

%hook _TtCC6Twitch34LeaderboardTopTabBarViewController10FooterView

- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideSubscribe defaultValue:NO]) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

%end

// ─── Auto-Accept Chat Rules & Mature Content Gates ──────────────────────────

%hook _TtC6Twitch16ChatRulesManager

- (id)initWithChannelID:(unsigned int)channelID {
    if (channelID > 0 && [TWImmortalSettings boolForKey:kTIAutoAcceptChatRules defaultValue:YES]) {
        NSUserDefaults *defs = [NSUserDefaults standardUserDefaults];
        NSArray *existing = [defs arrayForKey:@"tv.twitch.chatRulesAcknowledged"];
        NSNumber *chNum = @(channelID);
        if (![existing containsObject:chNum]) {
            NSMutableArray *updated = existing ? [existing mutableCopy] : [NSMutableArray array];
            [updated addObject:chNum];
            [defs setObject:updated forKey:@"tv.twitch.chatRulesAcknowledged"];
        }
    }
    return %orig(channelID);
}

%end

static char ti_rulesAutoAcceptedKey;

static UIButton *ti_findAcceptButtonInView(UIView *view) {
    if (!view) return nil;
    UIButton *best = nil;
    for (UIView *sub in view.subviews) {
        if (sub.hidden || sub.alpha < 0.05) continue;
        if ([sub isKindOfClass:[UIButton class]]) {
            UIButton *btn = (UIButton *)sub;
            if (btn.enabled && btn.userInteractionEnabled) {
                NSString *title = btn.currentTitle ?: btn.titleLabel.text ?: @"";
                if (title.length > 0) {
                    return btn;
                }
                if (!best) best = btn;
            }
        }
        UIButton *nested = ti_findAcceptButtonInView(sub);
        if (nested) return nested;
    }
    return best;
}

%hook _TtC6Twitch30ChannelChatRulesViewController

- (void)viewDidAppear:(BOOL)animated {
    %orig;
    if (![TWImmortalSettings boolForKey:kTIAutoAcceptChatRules defaultValue:YES]) {
        return;
    }
    if ([objc_getAssociatedObject(self, &ti_rulesAutoAcceptedKey) boolValue]) {
        return;
    }
    objc_setAssociatedObject(self, &ti_rulesAutoAcceptedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak typeof(self) weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        _TtC6Twitch30ChannelChatRulesViewController *strongSelf = weakSelf;
        if (!strongSelf || !strongSelf.view.window) return;
        UIButton *acceptBtn = ti_findAcceptButtonInView(strongSelf.view);
        if ([strongSelf respondsToSelector:@selector(handleButton:)]) {
            [strongSelf handleButton:acceptBtn];
        } else if (acceptBtn) {
            [acceptBtn sendActionsForControlEvents:UIControlEventTouchUpInside];
        }
    });
}

%end

%hook _TtC6Twitch31MatureContentFlaggingBannerView

- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIAutoDismissPrompts defaultValue:NO]) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

%end

%hook _TtC6Twitch24MatureContentWarningView

- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIAutoDismissPrompts defaultValue:NO]) {
        self.hidden = YES;
        self.alpha = 0.0;
    }
}

%end

// ─── Keep Deleted Messages (Anti-Delete) ────────────────────────────────────

%hook _TtC6Twitch31ChannelChatConnectionController

- (BOOL)deleteMessageWithID:(id)msgID {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return NO;
    }
    return %orig;
}

- (void)clearMessagesFromUserWithID:(unsigned int)uid {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return;
    }
    %orig;
}

- (void)clearMessagesFromChatLog:(id)log {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

%hook TWTwitchChatAdapter

- (void)chatChannelMessageDeletedForUser:(unsigned int)u channel:(unsigned int)ch deletedMessageID:(id)mid senderLoginName:(id)s messageContent:(id)c {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return;
    }
    %orig;
}

- (void)chatChannelUserMessagesClearedForMaybeUser:(id)u channel:(id)ch clearUser:(id)cu {
    if ([TWImmortalSettings boolForKey:kTIKeepDeletedMessages defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

// ─── Confirm Follow / Unfollow + Hide Subscribe Buttons ─────────────────────

static BOOL ti_bypassFollowConfirm = NO;

static UIViewController *ti_topViewController(void) {
    UIWindow *keyWin = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]] && scene.activationState == UISceneActivationStateForegroundActive) {
            for (UIWindow *w in ((UIWindowScene *)scene).windows) {
                if (w.isKeyWindow) { keyWin = w; break; }
            }
        }
        if (keyWin) break;
    }
    UIViewController *vc = keyWin.rootViewController;
    while (vc.presentedViewController) {
        vc = vc.presentedViewController;
    }
    return vc;
}

static NSMutableArray<NSString *> *ti_toastQueue = nil;
static BOOL ti_toastShowing = NO;
static BOOL ti_toastObserverRegistered = NO;
static BOOL ti_toastRetryScheduled = NO;
static CGFloat ti_keyboardHeight = 0.0;

static UIWindow *ti_activeToastWindow(void) {
    UIWindow *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]] || scene.activationState != UISceneActivationStateForegroundActive) {
            continue;
        }
        UIWindowScene *ws = (UIWindowScene *)scene;
        for (UIWindow *w in ws.windows) {
            if (w.hidden || w.alpha <= 0.01) continue;
            if (w.isKeyWindow) return w;
            if (w.windowLevel == UIWindowLevelNormal) {
                fallback = w;
            }
        }
    }
    return fallback;
}

static BOOL ti_isVideoLayer(CALayer *layer) {
    if (!layer || layer.hidden || layer.opacity <= 0.01) return NO;
    if ([layer isKindOfClass:[AVPlayerLayer class]] || [layer isKindOfClass:[AVSampleBufferDisplayLayer class]]) {
        return YES;
    }
    for (CALayer *sub in layer.sublayers) {
        if ([sub isKindOfClass:[AVPlayerLayer class]] || [sub isKindOfClass:[AVSampleBufferDisplayLayer class]]) {
            if (!sub.hidden && sub.opacity > 0.01 && sub.bounds.size.width >= 100.0 && sub.bounds.size.height >= 60.0) {
                return YES;
            }
        }
    }
    return NO;
}

static CGRect ti_findVisibleVideoRect(UIView *view, UIWindow *win) {
    if (!view || view.hidden || view.alpha <= 0.01) return CGRectZero;
    CGRect result = CGRectZero;
    NSString *cls = NSStringFromClass(view.class);
    BOOL isVideoView = ti_isVideoLayer(view.layer) ||
                       [cls containsString:@"VideoPlayerView"] ||
                       [cls containsString:@"PlayerLayerView"] ||
                       [cls containsString:@"IVSPlayerView"] ||
                       [cls containsString:@"HLSPlayerView"];
    if (isVideoView) {
        CGRect r = [view convertRect:view.bounds toView:win];
        r = CGRectIntersection(r, win.bounds);
        if (!CGRectIsNull(r) && r.size.width >= 120.0 && r.size.height >= 70.0) {
            result = r;
        }
    }
    for (UIView *sub in view.subviews) {
        CGRect subRect = ti_findVisibleVideoRect(sub, win);
        if (!CGRectIsEmpty(subRect)) {
            result = CGRectIsEmpty(result) ? subRect : CGRectUnion(result, subRect);
        }
    }
    return result;
}

static void ti_drainToastQueue(void);

static void ti_scheduleToastRetry(void) {
    if (ti_toastRetryScheduled) return;
    ti_toastRetryScheduled = YES;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        ti_toastRetryScheduled = NO;
        ti_drainToastQueue();
    });
}

static void ti_drainToastQueue(void) {
    if (ti_toastShowing || !ti_toastQueue.count) return;
    UIWindow *targetWin = ti_activeToastWindow();
    if (!targetWin) return;

    CGFloat winW = targetWin.bounds.size.width;
    CGFloat winH = targetWin.bounds.size.height;
    NSString *message = ti_toastQueue.firstObject;

    UILabel *measureLabel = [[UILabel alloc] init];
    measureLabel.text = message;
    measureLabel.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    measureLabel.numberOfLines = 2;
    CGFloat maxTextW = MAX(120.0, winW - 72.0);
    CGSize fit = [measureLabel sizeThatFits:CGSizeMake(maxTextW, 60.0)];
    CGFloat w = MIN(winW - 40.0, fit.width + 32.0);
    CGFloat h = MAX(36.0, fit.height + 16.0);
    CGFloat x = (winW - w) / 2.0;

    CGRect videoRect = ti_findVisibleVideoRect(targetWin, targetWin);
    CGRect avoidRect = CGRectIsEmpty(videoRect) ? CGRectZero : CGRectInset(videoRect, -6.0, -6.0);

    CGFloat bottomSafe = targetWin.safeAreaInsets.bottom;
    CGFloat topSafe = targetWin.safeAreaInsets.top;
    CGFloat bottomY = (ti_keyboardHeight > 0.0) ? (winH - ti_keyboardHeight - h - 12.0) : (winH - bottomSafe - h - 76.0);
    CGFloat belowVideoY = CGRectIsEmpty(videoRect) ? -1.0 : (CGRectGetMaxY(videoRect) + 12.0);
    CGFloat topY = topSafe + 10.0;

    CGFloat chosenY = -1.0;
    BOOL fromTop = NO;
    CGFloat candidates[3] = { bottomY, belowVideoY, topY };
    BOOL isTopSlot[3] = { NO, YES, YES };
    for (int i = 0; i < 3; i++) {
        CGFloat cy = candidates[i];
        if (cy < topSafe + 4.0 || cy + h > winH - 8.0) continue;
        CGRect candRect = CGRectMake(x, cy, w, h);
        if (CGRectIsEmpty(avoidRect) || !CGRectIntersectsRect(candRect, avoidRect)) {
            chosenY = cy;
            fromTop = isTopSlot[i];
            break;
        }
    }

    if (chosenY < 0.0) {
        // Fullscreen video covers all non-overlapping slots; defer until video exits fullscreen
        ti_scheduleToastRetry();
        return;
    }

    [ti_toastQueue removeObjectAtIndex:0];
    ti_toastShowing = YES;

    UIView *pill = [[UIView alloc] init];
    pill.userInteractionEnabled = NO;
    pill.backgroundColor = [[UIColor colorWithRed:0.09 green:0.09 blue:0.11 alpha:1.0] colorWithAlphaComponent:0.94];
    pill.layer.cornerRadius = 18.0;
    pill.layer.borderWidth = 1.0;
    pill.layer.borderColor = [TI_colorPurple() colorWithAlphaComponent:0.55].CGColor;
    pill.layer.shadowColor = [UIColor blackColor].CGColor;
    pill.layer.shadowOpacity = 0.35;
    pill.layer.shadowRadius = 8.0;
    pill.layer.shadowOffset = CGSizeMake(0, 3);
    pill.layer.zPosition = 9999.0;
    pill.alpha = 0.0;

    UILabel *label = [[UILabel alloc] init];
    label.text = message;
    label.textColor = [UIColor whiteColor];
    label.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
    label.textAlignment = NSTextAlignmentCenter;
    label.numberOfLines = 2;
    [pill addSubview:label];

    CGFloat slideOffset = fromTop ? -12.0 : 12.0;
    pill.frame = CGRectMake(x, chosenY + slideOffset, w, h);
    label.frame = CGRectInset(pill.bounds, 14.0, 6.0);
    [targetWin addSubview:pill];

    [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
        pill.alpha = 1.0;
        pill.frame = CGRectMake(x, chosenY, w, h);
    } completion:^(BOOL finished) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.4 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [UIView animateWithDuration:0.22 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
                pill.alpha = 0.0;
                pill.frame = CGRectMake(x, chosenY + slideOffset, w, h);
            } completion:^(BOOL done) {
                [pill removeFromSuperview];
                ti_toastShowing = NO;
                ti_drainToastQueue();
            }];
        });
    }];
}

void TI_showToast(NSString *message) {
    if (!message.length) return;
    NSString *copy = [message copy];
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!ti_toastQueue) {
            ti_toastQueue = [NSMutableArray array];
        }
        if (!ti_toastObserverRegistered) {
            ti_toastObserverRegistered = YES;
            NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
            [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    ti_drainToastQueue();
                });
            }];
            [nc addObserverForName:UIDeviceOrientationDidChangeNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.35 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    ti_drainToastQueue();
                });
            }];
            [nc addObserverForName:UIKeyboardWillShowNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
                CGRect kbFrame = [note.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
                ti_keyboardHeight = kbFrame.size.height;
            }];
            [nc addObserverForName:UIKeyboardWillHideNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification * _Nonnull note) {
                ti_keyboardHeight = 0.0;
            }];
        }
        if (ti_toastQueue.count < 5 && ![ti_toastQueue.lastObject isEqualToString:copy]) {
            [ti_toastQueue addObject:copy];
        }
        ti_drainToastQueue();
    });
}

static void ti_confirmFollowAction(void (^proceed)(void)) {
    UIViewController *top = ti_topViewController();
    if (!top) {
        ti_bypassFollowConfirm = YES;
        proceed();
        ti_bypassFollowConfirm = NO;
        return;
    }
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Confirm Follow"
                                                                   message:@"Follow or unfollow this channel?"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Confirm" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
        ti_bypassFollowConfirm = YES;
        proceed();
        ti_bypassFollowConfirm = NO;
    }]];
    [top presentViewController:alert animated:YES completion:nil];
}

%hook _TtC6Twitch31TheaterVideoContentMetadataView

- (void)didMoveToWindow {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideSubscribe defaultValue:NO]) {
        ti_hideIvarView(self, "subscribeIconButton");
    }
}

- (void)layoutSubviews {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideSubscribe defaultValue:NO]) {
        ti_hideIvarView(self, "subscribeIconButton");
    }
}

- (void)followButtonPressed {
    if ([TWImmortalSettings boolForKey:kTIConfirmFollow defaultValue:NO] && !ti_bypassFollowConfirm) {
        ti_confirmFollowAction(^{
            [self followButtonPressed];
        });
        return;
    }
    %orig;
}

%end

%hook _TtC6Twitch15ProfileInfoView

- (void)didMoveToWindow {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideSubscribe defaultValue:NO]) {
        ti_hideIvarView(self, "$__lazy_storage_$_subscribeButton");
    }
}

- (void)layoutSubviews {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideSubscribe defaultValue:NO]) {
        ti_hideIvarView(self, "$__lazy_storage_$_subscribeButton");
    }
}

- (void)followButtonTapped {
    if ([TWImmortalSettings boolForKey:kTIConfirmFollow defaultValue:NO] && !ti_bypassFollowConfirm) {
        ti_confirmFollowAction(^{
            [self followButtonTapped];
        });
        return;
    }
    %orig;
}

%end

%hook _TtC6Twitch8ChatRaid

- (id)initWithCurrentUserID:(unsigned int)userID sourceChannelID:(unsigned int)channelID listenForUpdates:(BOOL)listenForUpdates {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        listenForUpdates = NO;
    }
    return %orig(userID, channelID, listenForUpdates);
}

%end

%hook _TtC6Twitch15ChatRaidManager

- (void)chatControllerCreatedChatRaidWithNotification:(id)notification {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        TI_LOG("Blocked ChatRaidManager notification handling");
        return;
    }
    %orig;
}

%end

%hook TWChatRaidContainer

- (void)addChatRaid:(id)chatRaid {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES]) {
        return;
    }
    %orig;
}

%end

%hook _TtC6Twitch28TheaterPlaybackUICoordinator

- (void)launchTheaterForLiveStream:(id)liveStream raidID:(id)raidID analyticsContext:(id)analyticsContext discoveryPath:(id)discoveryPath medium:(id)medium allowRedirectingToWatchParty:(BOOL)allowRedirectingToWatchParty osPictureInPictureDisabled:(BOOL)osPictureInPictureDisabled completion:(id)completion {
    if ([TWImmortalSettings boolForKey:kTIDisableRaids defaultValue:YES] && raidID != nil) {
        if (![raidID isKindOfClass:[NSString class]] || [(NSString *)raidID length] > 0) {
            TI_LOG("Blocked raid theater redirect (raidID=%{public}@)", raidID);
            TI_handleStreamEndedForSleepTimer(@"raid blocked while sleep timer active");
            return;
        }
    }
    %orig;
}

%end

// ─── Generic Fallback View Cleanups ─────────────────────────────────────────

%hook UITextField

- (void)setPlaceholder:(NSString *)placeholder {
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        if (placeholder && [placeholder rangeOfString:@"Cheer" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            placeholder = @"Send a message...";
        }
    }
    %orig(placeholder);
}

%end

%hook UIButton

- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideClipButton defaultValue:NO]) {
        NSString *aid = self.accessibilityIdentifier;
        NSString *alabel = self.accessibilityLabel;
        if ((aid && [aid rangeOfString:@"clip" options:NSCaseInsensitiveSearch].location != NSNotFound) ||
            (alabel && [alabel rangeOfString:@"clip" options:NSCaseInsensitiveSearch].location != NSNotFound)) {
            NSString *superCls = self.superview ? NSStringFromClass(self.superview.class) : @"";
            if ([superCls containsString:@"TheaterPlayerControls"] ||
                [superCls containsString:@"VideoPosition"]) {
                self.hidden = YES;
                self.alpha = 0.0;
                self.frame = CGRectZero;
                self.userInteractionEnabled = NO;
                
            }
        }
    }
    if ([TWImmortalSettings boolForKey:kTIHideBits defaultValue:NO]) {
        NSString *aid = self.accessibilityIdentifier;
        NSString *alabel = self.accessibilityLabel;
        if ((aid && ([aid rangeOfString:@"bits" options:NSCaseInsensitiveSearch].location != NSNotFound || [aid rangeOfString:@"cheer" options:NSCaseInsensitiveSearch].location != NSNotFound)) ||
            (alabel && ([alabel rangeOfString:@"bits" options:NSCaseInsensitiveSearch].location != NSNotFound || [alabel rangeOfString:@"cheer" options:NSCaseInsensitiveSearch].location != NSNotFound))) {
            self.hidden = YES;
            self.alpha = 0.0;
            self.userInteractionEnabled = NO;
        }
    }
}

%end

static BOOL ti_isOurRow(UIViewController *vc, UITableView *tableView, NSIndexPath *indexPath) {
    NSInteger lastSection = [(id)vc numberOfSectionsInTableView:tableView] - 1;
    return (indexPath.section == lastSection &&
            indexPath.row == [(id)vc tableView:tableView numberOfRowsInSection:lastSection] - 1);
}

static void ti_collectLabelsAndImages(UIView *view, NSMutableArray<UILabel *> *labels, NSMutableArray<UIImageView *> *images) {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:UILabel.class] && ((UILabel *)sub).text.length) {
            [labels addObject:(UILabel *)sub];
        }
        if ([sub isKindOfClass:UIImageView.class]) {
            [images addObject:(UIImageView *)sub];
        }
        if (sub.subviews.count > 0) {
            ti_collectLabelsAndImages(sub, labels, images);
        }
    }
}

static BOOL ti_isTurboBarButtonItem(UIBarButtonItem *item) {
    if (!item) return NO;
    NSString *aid = item.accessibilityIdentifier;
    if (aid && [aid rangeOfString:@"turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    NSString *alabel = item.accessibilityLabel;
    if (alabel && [alabel rangeOfString:@"turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    UIView *cv = item.customView;
    if (cv) {
        NSString *caid = cv.accessibilityIdentifier;
        if (caid && [caid rangeOfString:@"turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
        NSString *clabel = cv.accessibilityLabel;
        if (clabel && [clabel rangeOfString:@"turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    }
    return NO;
}

static NSArray<UIBarButtonItem *> *ti_filterTurboBarItems(NSArray<UIBarButtonItem *> *items) {
    if (!items.count || ![TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) return items;
    NSMutableArray<UIBarButtonItem *> *filtered = nil;
    for (NSUInteger i = 0; i < items.count; i++) {
        UIBarButtonItem *it = items[i];
        if (ti_isTurboBarButtonItem(it)) {
            if (!filtered) {
                filtered = [NSMutableArray arrayWithCapacity:items.count - 1];
                for (NSUInteger j = 0; j < i; j++) [filtered addObject:items[j]];
            }
        } else if (filtered) {
            [filtered addObject:it];
        }
    }
    return filtered ?: items;
}

%hook UINavigationItem

- (void)setRightBarButtonItems:(NSArray<UIBarButtonItem *> *)items animated:(BOOL)animated {
    %orig(ti_filterTurboBarItems(items), animated);
}

- (void)setRightBarButtonItems:(NSArray<UIBarButtonItem *> *)items {
    %orig(ti_filterTurboBarItems(items));
}

%end

%hook _TtC6Twitch23TurboUpsellMetadataView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) {
        ((UIView *)self).hidden = YES;
        ((UIView *)self).alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) return CGSizeZero;
    return %orig;
}
%end

%hook _TtC6Twitch24TurboUpsellTableViewCell
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) {
        ((UIView *)self).hidden = YES;
        ((UIView *)self).alpha = 0.0;
    }
}
%end

%hook _TtC6Twitch26TurboUpsellTableHeaderView
- (void)didMoveToSuperview {
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) {
        ((UIView *)self).hidden = YES;
        ((UIView *)self).alpha = 0.0;
    }
}
- (CGSize)intrinsicContentSize {
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO]) return CGSizeZero;
    return %orig;
}
%end

static char ti_accountTurboIndexPathsKey;

static NSMutableSet<NSIndexPath *> *ti_accountTurboPaths(UITableView *tv) {
    if (!tv) return nil;
    NSMutableSet<NSIndexPath *> *set = objc_getAssociatedObject(tv, &ti_accountTurboIndexPathsKey);
    if (!set) {
        set = [NSMutableSet set];
        objc_setAssociatedObject(tv, &ti_accountTurboIndexPathsKey, set, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return set;
}

static BOOL ti_isAccountMenuTurboCell(UITableViewCell *cell) {
    if (!cell) return NO;
    NSString *aid = cell.accessibilityIdentifier;
    if (aid && [aid rangeOfString:@"turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) return YES;
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    NSMutableArray<UIImageView *> *images = [NSMutableArray array];
    ti_collectLabelsAndImages(cell.contentView, labels, images);
    for (UILabel *lbl in labels) {
        if (lbl.text && [lbl.text rangeOfString:@"Turbo" options:NSCaseInsensitiveSearch].location != NSNotFound) {
            return YES;
        }
    }
    return NO;
}

%hook _TtC6Twitch25AccountMenuViewController

- (void)viewDidLoad {
    %orig;
    ti_log(@"AccountMenuViewController loaded, registering Settings row");
}

- (void)viewWillAppear:(BOOL)animated {
    %orig;
    UITableView *tv = (UITableView *)[self.view.subviews filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(id obj, NSDictionary *bindings) {
        return [obj isKindOfClass:UITableView.class];
    }]].firstObject;
    [ti_accountTurboPaths(tv) removeAllObjects];
    [tv reloadData];
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    if (ti_isOurRow((UIViewController *)self, tableView, indexPath)) {
        return 50.0;
    }
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO] &&
        [ti_accountTurboPaths(tableView) containsObject:indexPath]) {
        return 0.0;
    }
    return %orig;
}

- (void)tableView:(UITableView *)tableView willDisplayCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (ti_isOurRow((UIViewController *)self, tableView, indexPath)) return;
    %orig;
    if ([TWImmortalSettings boolForKey:kTIHideTurbo defaultValue:NO] && ti_isAccountMenuTurboCell(cell)) {
        cell.hidden = YES;
        cell.alpha = 0.0;
        NSMutableSet<NSIndexPath *> *paths = ti_accountTurboPaths(tableView);
        if (![paths containsObject:indexPath]) {
            [paths addObject:indexPath];
            dispatch_async(dispatch_get_main_queue(), ^{
                @try {
                    [tableView beginUpdates];
                    [tableView endUpdates];
                } @catch (id ex) {}
            });
        }
    } else if (cell.hidden) {
        cell.hidden = NO;
        cell.alpha = 1.0;
    }
}

- (void)tableView:(UITableView *)tableView didEndDisplayingCell:(UITableViewCell *)cell forRowAtIndexPath:(NSIndexPath *)indexPath {
    if (ti_isOurRow((UIViewController *)self, tableView, indexPath)) return;
    %orig;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger rows = %orig;
    if (section == [(id)self numberOfSectionsInTableView:tableView] - 1) {
        rows++;
    }
    return rows;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSInteger lastSection = [(id)self numberOfSectionsInTableView:tableView] - 1;
    NSInteger ourRow = [(id)self tableView:tableView numberOfRowsInSection:lastSection] - 1;
    
    if (indexPath.section != lastSection || indexPath.row != ourRow) {
        return %orig;
    }
    
    UITableViewCell *cell = nil;
    if (ourRow >= 1) {
        NSIndexPath *template = [NSIndexPath indexPathForRow:ourRow - 1 inSection:lastSection];
        cell = %orig(tableView, template);
    }
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:@"TWImmortalCell"];
    }
    
    UIImage *shieldImage = [UIImage systemImageNamed:@"bolt.shield.fill"];
    if (!shieldImage) shieldImage = [UIImage systemImageNamed:@"shield.fill"];
    
    NSMutableArray<UILabel *> *labels = [NSMutableArray array];
    NSMutableArray<UIImageView *> *images = [NSMutableArray array];
    ti_collectLabelsAndImages(cell.contentView, labels, images);
    
    if (labels.count > 0) {
        labels.firstObject.text = @"TWImmortal";
        for (NSUInteger i = 1; i < labels.count; i++) labels[i].text = nil;
        if (cell.textLabel && cell.textLabel != labels.firstObject) {
            cell.textLabel.text = nil;
        }
    } else {
        cell.textLabel.text = @"TWImmortal";
    }
    
    if (images.count > 0) {
        images.firstObject.image = shieldImage;
        if (cell.imageView && cell.imageView != images.firstObject) {
            cell.imageView.image = nil;
        }
    } else {
        cell.imageView.image = shieldImage;
    }
    
    UIImage *chevronImg = [UIImage systemImageNamed:@"chevron.right"];
    UIImageView *chevronView = [[UIImageView alloc] initWithImage:chevronImg];
    chevronView.tintColor = [UIColor secondaryLabelColor];
    [chevronView sizeToFit];
    cell.accessoryView = chevronView;
    ti_log(@"Injected TWImmortal Settings row into AccountMenuViewController");
    
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (ti_isOurRow((UIViewController *)self, tableView, indexPath)) {
        [tableView deselectRowAtIndexPath:indexPath animated:YES];
        TWImmortalSettingsViewController *settingsVC = [TWImmortalSettingsViewController controller];
        [self.navigationController pushViewController:settingsVC animated:YES];
        return;
    }
    %orig;
}

%end

// ─── Player Gear Menu (TheaterOptionsHostingViewController) Settings Entry ──

static char ti_theaterFooterBarKey;
static char ti_theaterScrollInsetKey;

static void ti_applyBottomInsetToScrollViews(UIView *root, UIView *excludeView, CGFloat extraBottom) {
    if (!root || root == excludeView) return;
    if ([root isKindOfClass:[UIScrollView class]]) {
        UIScrollView *sv = (UIScrollView *)root;
        if (![objc_getAssociatedObject(sv, &ti_theaterScrollInsetKey) boolValue]) {
            objc_setAssociatedObject(sv, &ti_theaterScrollInsetKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            UIEdgeInsets ci = sv.contentInset;
            if (ci.bottom < extraBottom) {
                ci.bottom = extraBottom;
                sv.contentInset = ci;
            }
            UIEdgeInsets si = sv.verticalScrollIndicatorInsets;
            if (si.bottom < extraBottom) {
                si.bottom = extraBottom;
                sv.verticalScrollIndicatorInsets = si;
            }
        }
    }
    for (UIView *sub in root.subviews) {
        ti_applyBottomInsetToScrollViews(sub, excludeView, extraBottom);
    }
}

%hook _TtC6Twitch35TheaterOptionsHostingViewController

- (void)viewDidLoad {
    %orig;
    [self ti_ensureTWImmortalFooterBar];
}

- (void)viewDidLayoutSubviews {
    %orig;
    UIView *bar = [self ti_ensureTWImmortalFooterBar];
    if (bar) {
        [self.view bringSubviewToFront:bar];
        ti_applyBottomInsetToScrollViews(self.view, bar, 60.0);
    }
}

%new
- (UIView *)ti_ensureTWImmortalFooterBar {
    UIView *existing = objc_getAssociatedObject(self, &ti_theaterFooterBarKey);
    if (existing) {
        UILabel *sleepLbl = [existing viewWithTag:103];
        if ([sleepLbl isKindOfClass:[UILabel class]]) {
            NSInteger rem = TI_sleepTimerRemainingSeconds();
            sleepLbl.text = (rem > 0) ? [NSString stringWithFormat:@"%ldm", (long)((rem + 59) / 60)] : @"Sleep";
            sleepLbl.textColor = (rem > 0) ? TI_colorPurple() : TI_colorTextPrimary();
        }
        return existing;
    }

    UIView *container = [[UIView alloc] init];
    container.translatesAutoresizingMaskIntoConstraints = NO;
    container.backgroundColor = TI_colorSurface();

    UIView *sep = [[UIView alloc] init];
    sep.backgroundColor = TI_colorSeparator();
    sep.translatesAutoresizingMaskIntoConstraints = NO;
    [container addSubview:sep];

    UIControl *tapRow = [[UIControl alloc] init];
    tapRow.translatesAutoresizingMaskIntoConstraints = NO;
    [tapRow addTarget:self action:@selector(ti_openSettingsFromTheaterOptions) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:tapRow];

    UIImage *shieldImg = nil;
    if (@available(iOS 13.0, *)) {
        shieldImg = [UIImage systemImageNamed:@"bolt.shield.fill"];
        if (!shieldImg) shieldImg = [UIImage systemImageNamed:@"shield.fill"];
    }
    UIImageView *icon = [[UIImageView alloc] initWithImage:shieldImg];
    icon.tintColor = TI_colorPurple();
    icon.contentMode = UIViewContentModeScaleAspectFit;
    icon.translatesAutoresizingMaskIntoConstraints = NO;
    [tapRow addSubview:icon];

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.text = @"TWImmortal Settings";
    titleLbl.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
    titleLbl.textColor = TI_colorTextPrimary();
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;
    [tapRow addSubview:titleLbl];

    UIControl *sleepBtn = [[UIControl alloc] init];
    sleepBtn.translatesAutoresizingMaskIntoConstraints = NO;
    sleepBtn.backgroundColor = TI_colorControl();
    sleepBtn.layer.cornerRadius = 15.0;
    [sleepBtn addTarget:self action:@selector(ti_openSleepTimerFromTheaterOptions) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:sleepBtn];

    UIImage *sleepImg = nil;
    if (@available(iOS 13.0, *)) {
        sleepImg = [UIImage systemImageNamed:@"moon.zzz.fill"];
        if (!sleepImg) sleepImg = [UIImage systemImageNamed:@"timer"];
    }
    UIImageView *sleepIcon = [[UIImageView alloc] initWithImage:sleepImg];
    sleepIcon.tintColor = TI_colorPurple();
    sleepIcon.contentMode = UIViewContentModeScaleAspectFit;
    sleepIcon.translatesAutoresizingMaskIntoConstraints = NO;
    [sleepBtn addSubview:sleepIcon];

    UILabel *sleepLbl = [[UILabel alloc] init];
    sleepLbl.tag = 103;
    sleepLbl.font = [UIFont monospacedDigitSystemFontOfSize:13.5 weight:UIFontWeightSemibold];
    NSInteger rem = TI_sleepTimerRemainingSeconds();
    sleepLbl.text = (rem > 0) ? [NSString stringWithFormat:@"%ldm", (long)((rem + 59) / 60)] : @"Sleep";
    sleepLbl.textColor = (rem > 0) ? TI_colorPurple() : TI_colorTextPrimary();
    sleepLbl.translatesAutoresizingMaskIntoConstraints = NO;
    [sleepBtn addSubview:sleepLbl];

    [self.view addSubview:container];
    [NSLayoutConstraint activateConstraints:@[
        [container.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [container.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [container.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [sep.topAnchor constraintEqualToAnchor:container.topAnchor],
        [sep.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [sep.trailingAnchor constraintEqualToAnchor:container.trailingAnchor],
        [sep.heightAnchor constraintEqualToConstant:0.5],

        [tapRow.topAnchor constraintEqualToAnchor:sep.bottomAnchor],
        [tapRow.leadingAnchor constraintEqualToAnchor:container.leadingAnchor],
        [tapRow.trailingAnchor constraintEqualToAnchor:sleepBtn.leadingAnchor constant:-10.0],
        [tapRow.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [tapRow.heightAnchor constraintEqualToConstant:52.0],

        [icon.leadingAnchor constraintEqualToAnchor:tapRow.leadingAnchor constant:16.0],
        [icon.centerYAnchor constraintEqualToAnchor:tapRow.centerYAnchor],
        [icon.widthAnchor constraintEqualToConstant:22.0],
        [icon.heightAnchor constraintEqualToConstant:22.0],

        [titleLbl.leadingAnchor constraintEqualToAnchor:icon.trailingAnchor constant:12.0],
        [titleLbl.centerYAnchor constraintEqualToAnchor:tapRow.centerYAnchor],
        [titleLbl.trailingAnchor constraintLessThanOrEqualToAnchor:tapRow.trailingAnchor],

        [sleepBtn.centerYAnchor constraintEqualToAnchor:tapRow.centerYAnchor],
        [sleepBtn.trailingAnchor constraintEqualToAnchor:container.trailingAnchor constant:-14.0],
        [sleepBtn.heightAnchor constraintEqualToConstant:34.0],

        [sleepIcon.leadingAnchor constraintEqualToAnchor:sleepBtn.leadingAnchor constant:11.0],
        [sleepIcon.centerYAnchor constraintEqualToAnchor:sleepBtn.centerYAnchor],
        [sleepIcon.widthAnchor constraintEqualToConstant:16.0],
        [sleepIcon.heightAnchor constraintEqualToConstant:16.0],

        [sleepLbl.leadingAnchor constraintEqualToAnchor:sleepIcon.trailingAnchor constant:6.0],
        [sleepLbl.trailingAnchor constraintEqualToAnchor:sleepBtn.trailingAnchor constant:-12.0],
        [sleepLbl.centerYAnchor constraintEqualToAnchor:sleepBtn.centerYAnchor]
    ]];

    objc_setAssociatedObject(self, &ti_theaterFooterBarKey, container, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return container;
}

%new
- (void)ti_openSettingsFromTheaterOptions {
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:[TWImmortalSettingsViewController controller]];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

%new
- (void)ti_openSleepTimerFromTheaterOptions {
    __weak typeof(self) weakSelf = self;
    TI_presentSleepTimerSheetFromViewController(self, ^{
        [weakSelf ti_ensureTWImmortalFooterBar];
    });
}

%end

// ─── Tweak Initialization ────────────────────────────────────────────────────

%ctor {
    @autoreleasepool {
        %init;
        if (objc_getClass("__NSURLSessionWebSocketTask")) {
            %init(PrivateWS);
        }
        TI_LOG("TWImmortal loaded in %{public}@", NSProcessInfo.processInfo.processName);
        ti_log(@"TWImmortal initialized in process: %@ (PID %d)", NSProcessInfo.processInfo.processName, getpid());
        
        if ([TWImmortalSettings boolForKey:kTIHideStoriesDescriptions defaultValue:NO] ||
            [TWImmortalSettings boolForKey:kTIHideStories defaultValue:NO]) {
            [[NSUserDefaults standardUserDefaults] setBool:YES forKey:@"StoryCreatorHomeCallout_Dismissed"];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }

        
        TI_initDrops();
    }
}
