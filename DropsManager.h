#import <Foundation/Foundation.h>

#ifdef __cplusplus
extern "C" {
#endif

// Stash GQL headers from passing requests (Authorization, client-id, client-integrity, etc.)
void TI_stashGQLHeaders(NSURLRequest *request);

// Inspect GQL response bytes for channel points and drops
void TI_checkPointsInResponse(NSData *data, NSURLRequest *request);
void TI_checkDropsInResponse(NSData *data, NSURLRequest *request);

// Inspect WebSocket frames for channel points and drops
void TI_checkPointsInFrame(NSString *frame);
void TI_checkDropsInFrame(NSString *frame);

// Periodic drops inventory polling & claiming
void TI_checkInventoryAndClaimAll(void);

// Initialize Drops & Points manager
void TI_initDrops(void);

// File logger helper
void TI_fileLog(NSString *msg);

#ifdef __cplusplus
}
#endif
