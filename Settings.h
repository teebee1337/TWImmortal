#import <UIKit/UIKit.h>

#define TI_VERSION                  @"2027-HOHO.3"
#define TI_GITHUB_URL               @"https://github.com/teebee1337/TWImmortal"
#define TI_SUPPORT_URL              @"https://buymeacoffee.com/turkbro"

// TWImmortal Preference Keys
#define kTIFeedAds                  @"kTIFeedAds"                  // Block sponsored / headliner feed ads
#define kTIClientAds                @"kTIClientAds"                // Neutralize VAST client ads
#define kTIBlockUpdateNag           @"kTIBlockUpdateNag"           // Suppress update popups & nag modals
#define kTIHideTurbo                @"kTIHideTurbo"                // Hide top-bar Turbo icon, Account Menu row & upsells (default: NO)

// Chat & Player Clean-up
#define kTIHideChatOverlays         @"kTIHideChatOverlays"         // Remove hype train & leaderboards (default: NO)
#define kTIHidePollsAndPinned       @"kTIHidePollsAndPinned"       // Remove pinned messages, polls, predictions & goals (default: NO)
#define kTIHideBits                 @"kTIHideBits"                 // Remove "cheer with bits" stuff & bits buttons (default: NO)
#define kTIHideClipButton           @"kTIHideClipButton"           // Remove clip icon from player controls (default: NO)
#define kTIEnablePiP                @"kTIEnablePiP"                // Picture-in-Picture (default: YES)
#define kTIDisableRaids             @"kTIDisableRaids"             // Block outgoing raids & automatic stream redirects (default: YES)
#define kTIHideChatHeader           @"kTIHideChatHeader"           // Hide chat header bar & extension/plugin buttons (default: NO)
#define kTIHideSubscribe            @"kTIHideSubscribe"            // Hide Subscribe / Gift Sub buttons (default: NO)
#define kTIAutoDismissPrompts       @"kTIAutoDismissPrompts"       // Hide mature content warning banners (default: NO)
#define kTIAutoAcceptChatRules      @"kTIAutoAcceptChatRules"      // Automatically accept channel chat rules (default: YES)
#define kTIKeepDeletedMessages      @"kTIKeepDeletedMessages"      // Anti-delete: keep mod-deleted chat messages (default: YES)
#define kTIConfirmFollow            @"kTIConfirmFollow"            // Confirm before following/unfollowing (default: NO)
#define kTIBlockOfflineAutoplay     @"kTIBlockOfflineAutoplay"     // Block offline autoplay / up-next countdown (default: YES)
#define kTIAudioOnlyMode            @"kTIAudioOnlyMode"            // Prefer Audio-Only HLS stream (default: NO)
#define kTISleepLockScreen          @"kTISleepLockScreen"          // Lock screen when sleep timer expires (default: YES)
#define kTISleepStopOnStreamEnd     @"kTISleepStopOnStreamEnd"     // Trigger sleep shutdown if stream ends while timer active (default: YES)

// Automation & Rewards
#define kTIAutoClaimDrops           @"kTIAutoClaimDrops"           // Auto claim Twitch drops & campaign rewards
#define kTIAutoClaimPoints          @"kTIAutoClaimPoints"          // Auto claim community channel points
#define kTIBackgroundAudio          @"kTIBackgroundAudio"          // Background audio playback
#define kTIDisableWatchLimit        @"kTIDisableWatchLimit"        // Bypass feed preview watch time limit

// Feed & Discovery Clean-up
#define kTIHideStories              @"kTIHideStories"              // Hide stories carousel & avatar rings
#define kTIHideClips                @"kTIHideClips"                // Remove short-form videos, reels, shorts & clips
#define kTIHideStoriesDescriptions  @"kTIHideStoriesDescriptions"  // Remove front-page story descriptions & promos
#define kTIHideFollowingClutter     @"kTIHideFollowingClutter"     // Hide Recommended & Offline sections on Following tab (default: NO)

// Diagnostics & Proxy Configuration
#define kTIDebugLogging             @"kTIDebugLogging"             // Enable capped file debug logging (default: NO)
#define kTILastCustomSleepMins      @"kTILastCustomSleepMins"      // Last custom sleep timer minutes
#define kTIUseControlD              @"kTIUseControlD"              // Prioritize Control D DoH before HTTP proxy (default: NO)
#define kTIControlDURL              @"kTIControlDURL"              // Control D DoH endpoint URL (or multiple comma/newline separated)
#define kTIControlDRacing           @"kTIControlDRacing"           // Race multiple Control D endpoints for clean ad-free stream (default: YES)
#define kTIStripAdSegments          @"kTIStripAdSegments"          // Inspect variant manifests and strip stitched ads (default: YES)
#define kTICustomProxyAddress       @"kTICustomProxyAddress"       // Custom proxy address
#define kTIUseCustomProxy           @"kTIUseCustomProxy"           // Toggle for custom proxy

#define TI_DEFAULT_CONTROLD_URL     @""

void TI_setSleepTimerMinutes(NSInteger minutes);
NSInteger TI_sleepTimerRemainingSeconds(void);
void TI_registerActivePlayer(id player);
void TI_handleStreamEndedForSleepTimer(NSString *reason);
void TI_promptCustomSleepTimerFromViewController(UIViewController *presenter, void (^onUpdated)(void));
void TI_presentSleepTimerSheetFromViewController(UIViewController *presenter, void (^onUpdated)(void));
void TI_showToast(NSString *message);
NSString *TI_debugLogPath(void);
void TI_writeDebugLog(NSString *tag, NSString *msg);
BOOL TI_isValidProxyAddress(NSString *address);
NSArray<NSString *> *TI_parseProxyAddresses(NSString *rawAddresses);
NSString *TI_normalizeControlDURL(NSString *rawURL);
NSArray<NSString *> *TI_parseControlDURLs(NSString *rawURLs);
void TI_testActiveProxy(void (^completion)(BOOL ok, NSString *summary));

UIColor *TI_colorBackground(void);
UIColor *TI_colorSurface(void);
UIColor *TI_colorControl(void);
UIColor *TI_colorSeparator(void);
UIColor *TI_colorTextPrimary(void);
UIColor *TI_colorTextSecondary(void);
UIColor *TI_colorPurple(void);
void TI_applyCharcoalNavBar(UINavigationBar *navBar);

@interface TWImmortalSettings : NSObject
+ (NSUserDefaults *)defaults;
+ (BOOL)boolForKey:(NSString *)key defaultValue:(BOOL)defaultValue;
+ (void)setBool:(BOOL)value forKey:(NSString *)key;
+ (NSString *)stringForKey:(NSString *)key defaultValue:(NSString *)defaultValue;
+ (void)setString:(NSString *)value forKey:(NSString *)key;
+ (NSString *)effectiveProxyAddress;
+ (NSArray<NSString *> *)effectiveProxyAddresses;
+ (NSString *)effectiveControlDURL;
+ (NSArray<NSString *> *)effectiveControlDURLs;
@end

@interface TWImmortalSettingsViewController : UITableViewController
+ (instancetype)controller;
@end
