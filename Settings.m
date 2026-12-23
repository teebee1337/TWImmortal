#import "Settings.h"
#import "TWImmortalIconData.h"
#import <AudioToolbox/AudioToolbox.h>
#import <objc/runtime.h>

@implementation TWImmortalSettings

+ (NSUserDefaults *)defaults {
    return [NSUserDefaults standardUserDefaults];
}

+ (BOOL)boolForKey:(NSString *)key defaultValue:(BOOL)defaultValue {
    if ([[self defaults] objectForKey:key] == nil) {
        return defaultValue;
    }
    return [[self defaults] boolForKey:key];
}

+ (void)setBool:(BOOL)value forKey:(NSString *)key {
    [[self defaults] setBool:value forKey:key];
    [[self defaults] synchronize];
}

+ (NSString *)stringForKey:(NSString *)key defaultValue:(NSString *)defaultValue {
    NSString *val = [[self defaults] stringForKey:key];
    return val ? val : defaultValue;
}

+ (void)setString:(NSString *)value forKey:(NSString *)key {
    [[self defaults] setObject:value forKey:key];
    [[self defaults] synchronize];
}

+ (NSString *)savedProxyAddress {
    NSString *custom = [[self stringForKey:kTICustomProxyAddress defaultValue:@""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return custom.length > 0 ? custom : @"";
}

+ (NSArray<NSString *> *)savedProxyAddresses {
    return TI_parseProxyAddresses([self savedProxyAddress]);
}

+ (NSString *)effectiveProxyAddress {
    if ([self boolForKey:kTIUseCustomProxy defaultValue:NO]) {
        return [self savedProxyAddress];
    }
    return @"";
}

+ (NSArray<NSString *> *)effectiveProxyAddresses {
    NSString *raw = [self effectiveProxyAddress];
    return TI_parseProxyAddresses(raw);
}

+ (NSString *)effectiveControlDURL {
    NSString *custom = [[self stringForKey:kTIControlDURL defaultValue:@""] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return custom.length > 0 ? custom : @"";
}

+ (NSArray<NSString *> *)effectiveControlDURLs {
    NSString *raw = [self effectiveControlDURL];
    return TI_parseControlDURLs(raw);
}

@end

NSString *TI_debugLogPath(void) {
    NSString *docDir = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return docDir ? [docDir stringByAppendingPathComponent:@"twimmortal.log"] : nil;
}

static dispatch_queue_t ti_logQueue(void) {
    static dispatch_queue_t q;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        q = dispatch_queue_create("com.turkbro.twimmortal.log", DISPATCH_QUEUE_SERIAL);
    });
    return q;
}

void TI_writeDebugLog(NSString *tag, NSString *msg) {
    if (!msg.length) return;
    if (![TWImmortalSettings boolForKey:kTIDebugLogging defaultValue:NO]) return;
    NSString *prefix = tag.length ? tag : @"TWImmortal";
    NSLog(@"[%@] %@", prefix, msg);
    NSString *entry = [NSString stringWithFormat:@"%@ [%@] %@\n", [NSDate date], prefix, msg];
    dispatch_async(ti_logQueue(), ^{
        @try {
            NSString *path = TI_debugLogPath();
            if (!path) return;
            NSFileManager *fm = [NSFileManager defaultManager];
            NSDictionary *attrs = [fm attributesOfItemAtPath:path error:nil];
            unsigned long long fileSize = [attrs fileSize];
            NSData *data = [entry dataUsingEncoding:NSUTF8StringEncoding];
            if (!data.length) return;
            if (!attrs || fileSize > (200 * 1024)) {
                [fm createFileAtPath:path contents:data attributes:nil];
            } else {
                NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:path];
                if (fh) {
                    [fh seekToEndOfFile];
                    [fh writeData:data];
                    [fh closeFile];
                } else {
                    [fm createFileAtPath:path contents:data attributes:nil];
                }
            }
        } @catch (id ex) {}
    });
}

NSString *TI_normalizeControlDURL(NSString *rawURL) {
    NSString *trimmed = [(rawURL ?: @"") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0) return @"";
    if (![trimmed hasPrefix:@"https://"] && ![trimmed hasPrefix:@"http://"]) {
        trimmed = [@"https://" stringByAppendingString:trimmed];
    }
    NSURL *url = [NSURL URLWithString:trimmed];
    if (!url || !url.host.length || ![url.host containsString:@"."]) {
        return nil;
    }
    NSString *scheme = url.scheme.lowercaseString;
    if (![scheme isEqualToString:@"https"] && ![scheme isEqualToString:@"http"]) {
        return nil;
    }
    return trimmed;
}

NSArray<NSString *> *TI_parseControlDURLs(NSString *rawURLs) {
    if (!rawURLs.length) return @[];
    NSMutableOrderedSet<NSString *> *set = [NSMutableOrderedSet orderedSet];
    // Split by comma, semicolon, newline or tab
    NSCharacterSet *delims = [NSCharacterSet characterSetWithCharactersInString:@",;\n\r\t"];
    NSArray<NSString *> *tokens = [rawURLs componentsSeparatedByCharactersInSet:delims];
    for (NSString *t in tokens) {
        NSString *norm = TI_normalizeControlDURL(t);
        if (norm.length > 0) {
            [set addObject:norm];
        }
    }
    return [set array];
}

NSArray<NSString *> *TI_parseProxyAddresses(NSString *rawAddresses) {
    if (!rawAddresses.length) return @[];
    NSMutableOrderedSet<NSString *> *set = [NSMutableOrderedSet orderedSet];
    NSCharacterSet *delims = [NSCharacterSet characterSetWithCharactersInString:@",;\n\r\t"];
    NSArray<NSString *> *tokens = [rawAddresses componentsSeparatedByCharactersInSet:delims];
    for (NSString *t in tokens) {
        NSString *trimmed = [t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        if (trimmed.length > 0 && TI_isValidProxyAddress(trimmed)) {
            [set addObject:trimmed];
        }
    }
    return [set array];
}

@interface TIControlDEndpointsViewController : UIViewController
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) UITextView *textView;
@end

@implementation TIControlDEndpointsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Control D Endpoints";
    self.view.backgroundColor = TI_colorBackground();
    TI_applyCharcoalNavBar(self.navigationController.navigationBar);

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self
                                                                                          action:@selector(cancelTapped)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemSave
                                                                                           target:self
                                                                                           action:@selector(saveTapped)];

    UILabel *header = [[UILabel alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    header.text = @"Enter one Control D DoH URL per line.\nWhen multiple endpoints are provided, TWImmortal queries them in parallel and selects the clean, ad-free stream.";
    header.textColor = TI_colorTextSecondary();
    header.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    header.numberOfLines = 0;
    [self.view addSubview:header];

    self.textView = [[UITextView alloc] init];
    self.textView.translatesAutoresizingMaskIntoConstraints = NO;
    self.textView.backgroundColor = TI_colorSurface();
    self.textView.textColor = TI_colorTextPrimary();
    self.textView.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    self.textView.layer.cornerRadius = 10.0;
    self.textView.layer.masksToBounds = YES;
    self.textView.keyboardType = UIKeyboardTypeURL;
    self.textView.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.textView.autocorrectionType = UITextAutocorrectionTypeNo;
    self.textView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);

    NSArray<NSString *> *urls = [TWImmortalSettings effectiveControlDURLs];
    if (urls.count > 0) {
        self.textView.text = [urls componentsJoinedByString:@"\n"];
    } else {
        self.textView.text = @"";
    }
    [self.view addSubview:self.textView];

    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
        [header.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [header.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [self.textView.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:12],
        [self.textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [self.textView.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor constant:-16]
    ]];

    [self.textView becomeFirstResponder];
}

- (void)cancelTapped {
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)commitEndpoints:(NSArray<NSString *> *)parsed {
    NSString *stored = [parsed componentsJoinedByString:@"\n"];
    [TWImmortalSettings setString:stored forKey:kTIControlDURL];
    [TWImmortalSettings setBool:(parsed.count > 0) forKey:kTIUseControlD];
    if (self.onSaved) self.onSaved();
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    [self.view endEditing:YES];
    NSString *raw = self.textView.text ?: @"";
    NSCharacterSet *delims = [NSCharacterSet characterSetWithCharactersInString:@",;\n\r\t"];
    NSUInteger nonEmptyCount = 0;
    for (NSString *t in [raw componentsSeparatedByCharactersInSet:delims]) {
        if ([t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length > 0) {
            nonEmptyCount++;
        }
    }
    NSArray<NSString *> *parsed = TI_parseControlDURLs(raw);
    if (nonEmptyCount > 0 && parsed.count == 0) {
        UIAlertController *err = [UIAlertController alertControllerWithTitle:@"Invalid Endpoints"
                                                                     message:@"Please enter valid DoH URLs such as https://dns.controld.com/your-id"
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [err addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:err animated:YES completion:nil];
        return;
    }
    if (parsed.count < nonEmptyCount) {
        NSUInteger skipped = nonEmptyCount - parsed.count;
        NSString *msg = [NSString stringWithFormat:@"%lu line%@ could not be parsed as a valid DoH URL. Save the %lu valid endpoint%@ or go back to edit?",
                         (unsigned long)skipped, skipped == 1 ? @"" : @"s",
                         (unsigned long)parsed.count, parsed.count == 1 ? @"" : @"s"];
        UIAlertController *warn = [UIAlertController alertControllerWithTitle:@"Some Endpoints Invalid"
                                                                      message:msg
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [warn addAction:[UIAlertAction actionWithTitle:@"Edit" style:UIAlertActionStyleCancel handler:nil]];
        [warn addAction:[UIAlertAction actionWithTitle:@"Save Valid Only" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            [self commitEndpoints:parsed];
        }]];
        [self presentViewController:warn animated:YES completion:nil];
        return;
    }
    [self commitEndpoints:parsed];
}

@end

@interface TIHTTPProxiesViewController : UIViewController
@property (nonatomic, copy) void (^onSaved)(void);
@property (nonatomic, strong) UITextView *textView;
@end

@implementation TIHTTPProxiesViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Custom HTTP Proxies";
    self.view.backgroundColor = TI_colorBackground();
    TI_applyCharcoalNavBar(self.navigationController.navigationBar);

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCancel
                                                                                          target:self
                                                                                          action:@selector(cancelTapped)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemSave
                                                                                           target:self
                                                                                           action:@selector(saveTapped)];

    UILabel *header = [[UILabel alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    header.text = @"Enter one HTTP/HTTPS proxy per line (host:port or user:pass@host:port).\nUsed for stream manifests (try ad-free regions like Bulgaria or Moldova).";
    header.textColor = TI_colorTextSecondary();
    header.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    header.numberOfLines = 0;
    [self.view addSubview:header];

    self.textView = [[UITextView alloc] init];
    self.textView.translatesAutoresizingMaskIntoConstraints = NO;
    self.textView.backgroundColor = TI_colorSurface();
    self.textView.textColor = TI_colorTextPrimary();
    self.textView.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightRegular];
    self.textView.layer.cornerRadius = 10.0;
    self.textView.layer.masksToBounds = YES;
    self.textView.keyboardType = UIKeyboardTypeURL;
    self.textView.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.textView.autocorrectionType = UITextAutocorrectionTypeNo;
    self.textView.textContainerInset = UIEdgeInsetsMake(12, 12, 12, 12);

    NSArray<NSString *> *proxies = [TWImmortalSettings savedProxyAddresses];
    if (proxies.count > 0) {
        self.textView.text = [proxies componentsJoinedByString:@"\n"];
    } else {
        self.textView.text = @"";
    }
    [self.view addSubview:self.textView];

    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:16],
        [header.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [header.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],

        [self.textView.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:12],
        [self.textView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:16],
        [self.textView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-16],
        [self.textView.bottomAnchor constraintEqualToAnchor:self.view.keyboardLayoutGuide.topAnchor constant:-16]
    ]];

    [self.textView becomeFirstResponder];
}

- (void)cancelTapped {
    [self.view endEditing:YES];
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)commitProxies:(NSArray<NSString *> *)parsed {
    NSString *stored = [parsed componentsJoinedByString:@"\n"];
    [TWImmortalSettings setString:stored forKey:kTICustomProxyAddress];
    [TWImmortalSettings setBool:(parsed.count > 0) forKey:kTIUseCustomProxy];
    if (self.onSaved) self.onSaved();
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveTapped {
    [self.view endEditing:YES];
    NSString *raw = self.textView.text ?: @"";
    NSCharacterSet *delims = [NSCharacterSet characterSetWithCharactersInString:@",;\n\r\t"];
    NSUInteger nonEmptyCount = 0;
    for (NSString *t in [raw componentsSeparatedByCharactersInSet:delims]) {
        if ([t stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length > 0) {
            nonEmptyCount++;
        }
    }
    NSArray<NSString *> *parsed = TI_parseProxyAddresses(raw);
    if (nonEmptyCount > 0 && parsed.count == 0) {
        UIAlertController *err = [UIAlertController alertControllerWithTitle:@"Invalid Proxy Address"
                                                                     message:@"Please enter valid proxies in host:port or user:pass@host:port format."
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [err addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:err animated:YES completion:nil];
        return;
    }
    if (parsed.count < nonEmptyCount) {
        NSUInteger skipped = nonEmptyCount - parsed.count;
        NSString *msg = [NSString stringWithFormat:@"%lu line%@ could not be parsed as a valid proxy. Save the %lu valid prox%@ or go back to edit?",
                         (unsigned long)skipped, skipped == 1 ? @"" : @"s",
                         (unsigned long)parsed.count, parsed.count == 1 ? @"y" : @"ies"];
        UIAlertController *warn = [UIAlertController alertControllerWithTitle:@"Some Proxies Invalid"
                                                                      message:msg
                                                               preferredStyle:UIAlertControllerStyleAlert];
        [warn addAction:[UIAlertAction actionWithTitle:@"Edit" style:UIAlertActionStyleCancel handler:nil]];
        [warn addAction:[UIAlertAction actionWithTitle:@"Save Valid Only" style:UIAlertActionStyleDefault handler:^(UIAlertAction * _Nonnull action) {
            [self commitProxies:parsed];
        }]];
        [self presentViewController:warn animated:YES completion:nil];
        return;
    }
    [self commitProxies:parsed];
}

@end

@interface TWImmortalSettingsViewController ()
@property (nonatomic, assign) BOOL testingProxy;
@end

@implementation TWImmortalSettingsViewController

UIColor *TI_colorBackground(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.055 green:0.055 blue:0.063 alpha:1.0]
            : [UIColor colorWithRed:0.969 green:0.969 blue:0.973 alpha:1.0];
    }];
}

UIColor *TI_colorSurface(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.094 green:0.094 blue:0.106 alpha:1.0]
            : [UIColor whiteColor];
    }];
}

UIColor *TI_colorControl(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.149 green:0.149 blue:0.173 alpha:1.0]
            : [UIColor colorWithRed:0.937 green:0.937 blue:0.945 alpha:1.0];
    }];
}

UIColor *TI_colorSeparator(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.184 green:0.184 blue:0.208 alpha:1.0]
            : [UIColor colorWithRed:0.871 green:0.871 blue:0.890 alpha:1.0];
    }];
}

UIColor *TI_colorTextPrimary(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.937 green:0.937 blue:0.945 alpha:1.0]
            : [UIColor colorWithRed:0.122 green:0.122 blue:0.137 alpha:1.0];
    }];
}

UIColor *TI_colorTextSecondary(void) {
    return [UIColor colorWithDynamicProvider:^UIColor *(UITraitCollection *tc) {
        return (tc.userInterfaceStyle == UIUserInterfaceStyleDark)
            ? [UIColor colorWithRed:0.678 green:0.678 blue:0.722 alpha:1.0]
            : [UIColor colorWithRed:0.325 green:0.325 blue:0.373 alpha:1.0];
    }];
}

UIColor *TI_colorPurple(void) {
    return [UIColor colorWithRed:0.569 green:0.275 blue:1.0 alpha:1.0];
}

void TI_applyCharcoalNavBar(UINavigationBar *navBar) {
    if (!navBar) return;
    navBar.tintColor = TI_colorPurple();
    if (@available(iOS 13.0, *)) {
        UINavigationBarAppearance *app = [[UINavigationBarAppearance alloc] init];
        [app configureWithOpaqueBackground];
        app.backgroundColor = TI_colorSurface();
        app.shadowColor = TI_colorSeparator();
        app.titleTextAttributes = @{NSForegroundColorAttributeName: TI_colorTextPrimary()};
        navBar.standardAppearance = app;
        navBar.scrollEdgeAppearance = app;
        navBar.compactAppearance = app;
    }
}

+ (instancetype)controller {
    UITableViewStyle style = UITableViewStyleGrouped;
    if (@available(iOS 13.0, *)) {
        style = UITableViewStyleInsetGrouped;
    }
    return [[self alloc] initWithStyle:style];
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"TWImmortal";
    self.view.backgroundColor = TI_colorBackground();
    self.tableView.backgroundColor = TI_colorBackground();
    self.tableView.separatorColor = TI_colorSeparator();
    TI_applyCharcoalNavBar(self.navigationController.navigationBar);

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 112.0)];
    header.backgroundColor = [UIColor clearColor];

    UIImageView *iconView = [[UIImageView alloc] init];
    NSData *iconData = [NSData dataWithBytesNoCopy:(void *)kTWImmortalIconPNG length:kTWImmortalIconPNGLength freeWhenDone:NO];
    iconView.image = [UIImage imageWithData:iconData scale:[UIScreen mainScreen].scale];
    iconView.contentMode = UIViewContentModeScaleAspectFill;
    iconView.layer.cornerRadius = 15.0;
    iconView.layer.masksToBounds = YES;
    iconView.layer.borderWidth = 0.5;
    iconView.layer.borderColor = TI_colorSeparator().CGColor;
    iconView.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *titleLbl = [[UILabel alloc] init];
    titleLbl.text = @"TWImmortal";
    titleLbl.font = [UIFont systemFontOfSize:20.0 weight:UIFontWeightBold];
    titleLbl.textColor = TI_colorTextPrimary();
    titleLbl.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *subLbl = [[UILabel alloc] init];
    subLbl.text = [NSString stringWithFormat:@"v%@ · Ad-block, drops & player suite", TI_VERSION];
    subLbl.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
    subLbl.textColor = TI_colorTextSecondary();
    subLbl.numberOfLines = 2;
    subLbl.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *textStack = [[UIStackView alloc] initWithArrangedSubviews:@[titleLbl, subLbl]];
    textStack.axis = UILayoutConstraintAxisVertical;
    textStack.spacing = 3.0;
    textStack.translatesAutoresizingMaskIntoConstraints = NO;

    UIStackView *rowStack = [[UIStackView alloc] initWithArrangedSubviews:@[iconView, textStack]];
    rowStack.axis = UILayoutConstraintAxisHorizontal;
    rowStack.alignment = UIStackViewAlignmentCenter;
    rowStack.spacing = 14.0;
    rowStack.translatesAutoresizingMaskIntoConstraints = NO;
    [header addSubview:rowStack];

    [NSLayoutConstraint activateConstraints:@[
        [iconView.widthAnchor constraintEqualToConstant:60.0],
        [iconView.heightAnchor constraintEqualToConstant:60.0],
        [rowStack.leadingAnchor constraintEqualToAnchor:header.leadingAnchor constant:20.0],
        [rowStack.trailingAnchor constraintEqualToAnchor:header.trailingAnchor constant:-20.0],
        [rowStack.centerYAnchor constraintEqualToAnchor:header.centerYAnchor constant:4.0]
    ]];
    self.tableView.tableHeaderView = header;
    
    // Add close button if modal
    if (self.navigationController.viewControllers.firstObject == self) {
        UIBarButtonItem *doneItem = [[UIBarButtonItem alloc] initWithTitle:@"Done"
                                                                     style:UIBarButtonItemStyleDone
                                                                    target:self
                                                                    action:@selector(dismissSelf)];
        self.navigationItem.rightBarButtonItem = doneItem;
    }
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (void)dismissSelf {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return 7;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch (section) {
        case 0: return @"Chat & Player Clean-up";
        case 1: return @"Sleep & Playback";
        case 2: return @"Automation & Rewards";
        case 3: return @"Feed & Stories Clean-up";
        case 4: return @"Ad-Blocking";
        case 5: return @"Ad-Block Proxy";
        case 6: return @"About & Diagnostics";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    switch (section) {
        case 0: return @"Removes chat clutter, header extension buttons, subscribe/bits buttons, clip icon, rules/mature gates, and keeps mod-deleted messages.";
        case 1: return @"Sleep timer pauses playback automatically. Disables raids and offline autoplay, and optionally forces Audio-Only streams.";
        case 2: return @"Automatically claims Twitch drop campaign rewards and community channel bonus points. Enables background audio playback.";
        case 3: return @"Eliminates short-form video feeds (reels, shorts, clips), stories tray, promos, and optional Recommended/Offline Following sections.";
        case 4: return @"Blocks feed/headliner ads, client VAST overlays, update popups and Turbo upsells. Configure Control D DoH or an HTTP proxy below to block live stream video ads.";
        case 5: return @"Manifest-only routing (never touches login, chat or video chunks). Set your own HTTP/HTTPS proxy or Control D DoH endpoint routed through an ad-free Twitch region such as Bulgaria.";
#ifdef TWIMMORTAL_JAILED
        case 6: return [NSString stringWithFormat:@"TWImmortal v%@ for iOS 15+ (Jailed / TrollStore).", TI_VERSION];
#elif defined(TWIMMORTAL_ROOTFUL)
        case 6: return [NSString stringWithFormat:@"TWImmortal v%@ for iOS 15+ (Rootful).", TI_VERSION];
#else
        case 6: return [NSString stringWithFormat:@"TWImmortal v%@ for iOS 15+ (Rootless).", TI_VERSION];
#endif
        default: return nil;
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch (section) {
        case 0: return 10;
        case 1: return 7;
        case 2: return 4;
        case 3: return 4;
        case 4: return 5;
        case 5: return 6;
        case 6: return 7;
        default: return 0;
    }
}

- (UISwitch *)createSwitchWithKey:(NSString *)key defaultValue:(BOOL)defaultValue {
    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = [TWImmortalSettings boolForKey:key defaultValue:defaultValue];
    sw.onTintColor = TI_colorPurple();
    [sw addTarget:self action:@selector(switchToggled:) forControlEvents:UIControlEventValueChanged];
    objc_setAssociatedObject(sw, "TI_PREF_KEY", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return sw;
}

- (void)switchToggled:(UISwitch *)sender {
    NSString *key = objc_getAssociatedObject(sender, "TI_PREF_KEY");
    if (key) {
        [TWImmortalSettings setBool:sender.isOn forKey:key];
        UIImpactFeedbackGenerator *feedback = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [feedback impactOccurred];
        
        if ([key isEqualToString:kTIUseCustomProxy] ||
            [key isEqualToString:kTIUseControlD]) {
            [self.tableView reloadSections:[NSIndexSet indexSetWithIndex:5] withRowAnimation:UITableViewRowAnimationAutomatic];
        }
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *CellIdentifier = @"TICell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:CellIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:CellIdentifier];
        UIView *selBg = [[UIView alloc] init];
        selBg.backgroundColor = TI_colorControl();
        cell.selectedBackgroundView = selBg;
    }
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.detailTextLabel.text = nil;
    cell.detailTextLabel.numberOfLines = 0;
    cell.backgroundColor = TI_colorSurface();
    cell.textLabel.textColor = TI_colorTextPrimary();
    cell.detailTextLabel.textColor = TI_colorTextSecondary();
    cell.selectionStyle = UITableViewCellSelectionStyleNone;

    if (indexPath.section == 0) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Hide Hype Train & Leaderboards";
                cell.detailTextLabel.text = @"Remove hype train banners and channel leaderboards";
                cell.accessoryView = [self createSwitchWithKey:kTIHideChatOverlays defaultValue:NO];
                break;
            case 1:
                cell.textLabel.text = @"Hide Pinned, Polls & Predictions";
                cell.detailTextLabel.text = @"Remove pinned chat, polls, predictions, and creator goals";
                cell.accessoryView = [self createSwitchWithKey:kTIHidePollsAndPinned defaultValue:NO];
                break;
            case 2:
                cell.textLabel.text = @"Hide Chat Header";
                cell.detailTextLabel.text = @"Remove chat header bar and extension/plugin buttons";
                cell.accessoryView = [self createSwitchWithKey:kTIHideChatHeader defaultValue:NO];
                break;
            case 3:
                cell.textLabel.text = @"Hide Bits & Cheer";
                cell.detailTextLabel.text = @"Remove 'cheer with bits' prompts and bit buttons";
                cell.accessoryView = [self createSwitchWithKey:kTIHideBits defaultValue:NO];
                break;
            case 4:
                cell.textLabel.text = @"Hide Subscribe Buttons";
                cell.detailTextLabel.text = @"Hide Subscribe and Gift Sub buttons in player & profile";
                cell.accessoryView = [self createSwitchWithKey:kTIHideSubscribe defaultValue:NO];
                break;
            case 5:
                cell.textLabel.text = @"Hide Clip Button";
                cell.detailTextLabel.text = @"Remove clip creation icon from player controls";
                cell.accessoryView = [self createSwitchWithKey:kTIHideClipButton defaultValue:NO];
                break;
            case 6:
                cell.textLabel.text = @"Auto-Accept Chat Rules";
                cell.detailTextLabel.text = @"Automatically acknowledge channel chat rules so you can chat right away";
                cell.accessoryView = [self createSwitchWithKey:kTIAutoAcceptChatRules defaultValue:YES];
                break;
            case 7:
                cell.textLabel.text = @"Hide Mature Content Warnings";
                cell.detailTextLabel.text = @"Hide mature content warning banners and overlays";
                cell.accessoryView = [self createSwitchWithKey:kTIAutoDismissPrompts defaultValue:NO];
                break;
            case 8:
                cell.textLabel.text = @"Keep Deleted Messages";
                cell.detailTextLabel.text = @"Prevent mod-deleted chat messages from disappearing";
                cell.accessoryView = [self createSwitchWithKey:kTIKeepDeletedMessages defaultValue:YES];
                break;
            case 9:
                cell.textLabel.text = @"Confirm Follow / Unfollow";
                cell.detailTextLabel.text = @"Ask before following or unfollowing a channel";
                cell.accessoryView = [self createSwitchWithKey:kTIConfirmFollow defaultValue:NO];
                break;
        }
    } else if (indexPath.section == 1) {
        switch (indexPath.row) {
            case 0: {
                cell.selectionStyle = UITableViewCellSelectionStyleDefault;
                cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
                cell.textLabel.text = @"Sleep Timer";
                NSInteger rem = TI_sleepTimerRemainingSeconds();
                if (rem > 0) {
                    NSInteger mins = (rem + 59) / 60;
                    cell.detailTextLabel.text = [NSString stringWithFormat:@"Active: %ldm remaining", (long)mins];
                } else {
                    cell.detailTextLabel.text = @"Off";
                }
                break;
            }
            case 1: {
                cell.textLabel.text = @"Lock Screen on Sleep Timer";
#ifdef TWIMMORTAL_JAILED
                cell.detailTextLabel.text = @"Unavailable on jailed devices (requires SpringBoard)";
                UISwitch *sw = [self createSwitchWithKey:kTISleepLockScreen defaultValue:NO];
                sw.on = NO;
                sw.enabled = NO;
                cell.accessoryView = sw;
#else
                cell.detailTextLabel.text = @"Lock device screen when sleep timer expires";
                cell.accessoryView = [self createSwitchWithKey:kTISleepLockScreen defaultValue:YES];
#endif
                break;
            }
            case 2:
                cell.textLabel.text = @"Stop Timer if Stream Ends";
                cell.detailTextLabel.text = @"Trigger sleep shutdown if stream goes offline while timer is active";
                cell.accessoryView = [self createSwitchWithKey:kTISleepStopOnStreamEnd defaultValue:YES];
                break;
            case 3:
                cell.textLabel.text = @"Disable Raids";
                cell.detailTextLabel.text = @"Block automatic stream redirects when a channel raids";
                cell.accessoryView = [self createSwitchWithKey:kTIDisableRaids defaultValue:YES];
                break;
            case 4:
                cell.textLabel.text = @"Block Offline Autoplay";
                cell.detailTextLabel.text = @"Stop Up-Next & hosted stream autoplay when stream ends";
                cell.accessoryView = [self createSwitchWithKey:kTIBlockOfflineAutoplay defaultValue:YES];
                break;
            case 5:
                cell.textLabel.text = @"Audio-Only Mode";
                cell.detailTextLabel.text = @"Force Audio-Only stream to save battery overnight";
                cell.accessoryView = [self createSwitchWithKey:kTIAudioOnlyMode defaultValue:NO];
                break;
            case 6:
                cell.textLabel.text = @"Picture-in-Picture";
                cell.detailTextLabel.text = @"Allow automatic PiP when leaving stream / app";
                cell.accessoryView = [self createSwitchWithKey:kTIEnablePiP defaultValue:YES];
                break;
        }
    } else if (indexPath.section == 2) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Auto-Claim Drops";
                cell.detailTextLabel.text = @"Automatically claim Twitch drop campaign rewards";
                cell.accessoryView = [self createSwitchWithKey:kTIAutoClaimDrops defaultValue:YES];
                break;
            case 1:
                cell.textLabel.text = @"Auto-Claim Channel Points";
                cell.detailTextLabel.text = @"Automatically collect bonus chest points";
                cell.accessoryView = [self createSwitchWithKey:kTIAutoClaimPoints defaultValue:YES];
                break;
            case 2:
                cell.textLabel.text = @"Background Audio Playback";
                cell.detailTextLabel.text = @"Keep stream sound playing when screen is locked";
                cell.accessoryView = [self createSwitchWithKey:kTIBackgroundAudio defaultValue:YES];
                break;
            case 3:
                cell.textLabel.text = @"Bypass Feed Watch Limit";
                cell.detailTextLabel.text = @"Prevent feed live preview from pausing";
                cell.accessoryView = [self createSwitchWithKey:kTIDisableWatchLimit defaultValue:YES];
                break;
        }
    } else if (indexPath.section == 3) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Hide Stories & Rings";
                cell.detailTextLabel.text = @"Remove top Stories bar and profile story rings";
                cell.accessoryView = [self createSwitchWithKey:kTIHideStories defaultValue:NO];
                break;
            case 1:
                cell.textLabel.text = @"Hide Short-Form & Clips";
                cell.detailTextLabel.text = @"Remove reels, shorts, discovery feed & clip shelves";
                cell.accessoryView = [self createSwitchWithKey:kTIHideClips defaultValue:NO];
                break;
            case 2:
                cell.textLabel.text = @"Hide Story Promos & Callouts";
                cell.detailTextLabel.text = @"Remove story intro cards and banners from front page";
                cell.accessoryView = [self createSwitchWithKey:kTIHideStoriesDescriptions defaultValue:NO];
                break;
            case 3:
                cell.textLabel.text = @"Hide Recommended & Offline";
                cell.detailTextLabel.text = @"Show only live followed channels on Following tab";
                cell.accessoryView = [self createSwitchWithKey:kTIHideFollowingClutter defaultValue:NO];
                break;
        }
    } else if (indexPath.section == 4) {
        switch (indexPath.row) {
            case 0:
                cell.textLabel.text = @"Feed & Headliner Ads";
                cell.detailTextLabel.text = @"Hide promoted streams and feed banners";
                cell.accessoryView = [self createSwitchWithKey:kTIFeedAds defaultValue:YES];
                break;
            case 1:
                cell.textLabel.text = @"Client VAST Ads";
                cell.detailTextLabel.text = @"Block client-side ad player overlay";
                cell.accessoryView = [self createSwitchWithKey:kTIClientAds defaultValue:YES];
                break;
            case 2:
                cell.textLabel.text = @"Block Update Popups";
                cell.detailTextLabel.text = @"Suppress Twitch app update and deprecation prompts";
                cell.accessoryView = [self createSwitchWithKey:kTIBlockUpdateNag defaultValue:YES];
                break;
            case 3:
                cell.textLabel.text = @"Hide Turbo Upsells & Icon";
                cell.detailTextLabel.text = @"Hide top-bar Turbo icon, Account Menu row and upsell banners";
                cell.accessoryView = [self createSwitchWithKey:kTIHideTurbo defaultValue:NO];
                break;
            case 4:
                cell.textLabel.text = @"Strip Ad Video Segments";
                cell.detailTextLabel.text = @"Filter stitched ad markers from stream playlists";
                cell.accessoryView = [self createSwitchWithKey:kTIStripAdSegments defaultValue:YES];
                break;
        }
    } else if (indexPath.section == 5) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Control D DoH";
            cell.detailTextLabel.text = @"Prioritized first; route Twitch through ad-free regions";
            cell.accessoryView = [self createSwitchWithKey:kTIUseControlD defaultValue:NO];
        } else if (indexPath.row == 1) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.textLabel.text = @"Control D Endpoints";
            NSArray<NSString *> *urls = [TWImmortalSettings effectiveControlDURLs];
            if (urls.count > 1) {
                cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu endpoints configured (multi-route race)", (unsigned long)urls.count];
            } else if (urls.count == 1) {
                cell.detailTextLabel.text = urls.firstObject;
            } else {
                cell.detailTextLabel.text = @"Not set (tap to configure)";
            }
        } else if (indexPath.row == 2) {
            cell.textLabel.text = @"Race Multiple Endpoints";
            cell.detailTextLabel.text = @"Query all DoH endpoints in parallel and pick the ad-free stream";
            cell.accessoryView = [self createSwitchWithKey:kTIControlDRacing defaultValue:YES];
        } else if (indexPath.row == 3) {
            cell.textLabel.text = @"Custom HTTP Proxy";
            cell.detailTextLabel.text = @"Fallback HTTP/HTTPS proxy for stream manifests";
            cell.accessoryView = [self createSwitchWithKey:kTIUseCustomProxy defaultValue:NO];
        } else if (indexPath.row == 4) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.textLabel.text = @"Custom Proxy Endpoints";
            NSArray<NSString *> *proxies = [TWImmortalSettings savedProxyAddresses];
            if (proxies.count > 1) {
                cell.detailTextLabel.text = [NSString stringWithFormat:@"%lu proxies configured", (unsigned long)proxies.count];
            } else if (proxies.count == 1) {
                cell.detailTextLabel.text = proxies.firstObject;
            } else {
                cell.detailTextLabel.text = @"Not set (tap to configure)";
            }
        } else if (indexPath.row == 5) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = self.testingProxy ? @"Testing Active Routes..." : @"Test Active Proxy / DoH";
            cell.textLabel.textColor = TI_colorPurple();
            cell.detailTextLabel.text = @"Verify connectivity of all configured DoH and proxy routes";
        }
    } else if (indexPath.section == 6) {
        if (indexPath.row == 0) {
            cell.textLabel.text = @"Debug File Logging";
            cell.detailTextLabel.text = @"Write capped (200 KB) diagnostic logs to Documents";
            cell.accessoryView = [self createSwitchWithKey:kTIDebugLogging defaultValue:NO];
        } else if (indexPath.row == 1) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.textLabel.text = @"Share Debug Log";
            cell.detailTextLabel.text = @"Export twimmortal.log for bug reports";
        } else if (indexPath.row == 2) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.textLabel.text = @"Reset All Settings";
            cell.textLabel.textColor = [UIColor systemRedColor];
            cell.detailTextLabel.text = @"Restore all TWImmortal toggles to defaults";
        } else if (indexPath.row == 3) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.textLabel.text = @"GitHub";
            cell.detailTextLabel.text = @"github.com/teebee1337/TWImmortal";
        } else if (indexPath.row == 4) {
            cell.selectionStyle = UITableViewCellSelectionStyleDefault;
            cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            cell.textLabel.text = @"Support / Buy Me A Coffee";
            cell.detailTextLabel.text = @"buymeacoffee.com/turkbro";
        } else if (indexPath.row == 5) {
            cell.textLabel.text = @"Version";
            cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ (Release)", TI_VERSION];
        } else if (indexPath.row == 6) {
            cell.textLabel.text = @"Platform";
#ifdef TWIMMORTAL_JAILED
            cell.detailTextLabel.text = @"iOS 15.0+ (Jailed / TrollStore)";
#elif defined(TWIMMORTAL_ROOTFUL)
            cell.detailTextLabel.text = @"iOS 15.0+ (Rootful)";
#else
            cell.detailTextLabel.text = @"iOS 15.0+ (Rootless)";
#endif
        }
    }

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row == 0) {
        [self promptSleepTimer];
    } else if (indexPath.section == 5 && indexPath.row == 1) {
        [self promptControlDURL];
    } else if (indexPath.section == 5 && indexPath.row == 4) {
        [self promptCustomProxy];
    } else if (indexPath.section == 5 && indexPath.row == 5) {
        [self testActiveProxyRow];
    } else if (indexPath.section == 6 && indexPath.row == 1) {
        [self shareDebugLogFromIndexPath:indexPath];
    } else if (indexPath.section == 6 && indexPath.row == 2) {
        [self promptResetAllSettings];
    } else if (indexPath.section == 6 && indexPath.row == 3) {
        NSURL *url = [NSURL URLWithString:TI_GITHUB_URL];
        if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    } else if (indexPath.section == 6 && indexPath.row == 4) {
        NSURL *url = [NSURL URLWithString:TI_SUPPORT_URL];
        if (url) [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:nil];
    }
}

- (void)promptResetAllSettings {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Reset All Settings"
                                                                   message:@"Restore all TWImmortal preferences to their default values?"
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Reset" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
        NSUserDefaults *defs = [TWImmortalSettings defaults];
        for (NSString *key in [defs.dictionaryRepresentation allKeys]) {
            if ([key hasPrefix:@"kTI"]) {
                [defs removeObjectForKey:key];
            }
        }
        [defs synchronize];
        TI_setSleepTimerMinutes(0);
        [self.tableView reloadData];
        TI_showToast(@"TWImmortal settings reset");
    }]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)promptSleepTimer {
    __weak typeof(self) weakSelf = self;
    TI_presentSleepTimerSheetFromViewController(self, ^{
        [weakSelf.tableView reloadRowsAtIndexPaths:@[[NSIndexPath indexPathForRow:0 inSection:1]] withRowAnimation:UITableViewRowAnimationAutomatic];
    });
}

- (void)promptControlDURL {
    TIControlDEndpointsViewController *vc = [[TIControlDEndpointsViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    vc.onSaved = ^{
        [weakSelf.tableView reloadSections:[NSIndexSet indexSetWithIndex:5] withRowAnimation:UITableViewRowAnimationAutomatic];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)promptCustomProxy {
    TIHTTPProxiesViewController *vc = [[TIHTTPProxiesViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    vc.onSaved = ^{
        [weakSelf.tableView reloadSections:[NSIndexSet indexSetWithIndex:5] withRowAnimation:UITableViewRowAnimationAutomatic];
    };
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [self presentViewController:nav animated:YES completion:nil];
}

- (void)testActiveProxyRow {
    if (self.testingProxy) return;
    self.testingProxy = YES;
    NSIndexPath *testRow = [NSIndexPath indexPathForRow:5 inSection:5];
    [self.tableView reloadRowsAtIndexPaths:@[testRow] withRowAnimation:UITableViewRowAnimationNone];
    __weak typeof(self) weakSelf = self;
    TI_testActiveProxy(^(BOOL ok, NSString *summary) {
        __strong typeof(weakSelf) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.testingProxy = NO;
        [strongSelf.tableView reloadRowsAtIndexPaths:@[testRow] withRowAnimation:UITableViewRowAnimationNone];
        UIAlertController *res = [UIAlertController alertControllerWithTitle:(ok ? @"Proxy Test Passed" : @"Proxy Test Failed")
                                                                     message:summary
                                                              preferredStyle:UIAlertControllerStyleAlert];
        [res addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [strongSelf presentViewController:res animated:YES completion:nil];
    });
}

- (void)shareDebugLogFromIndexPath:(NSIndexPath *)indexPath {
    NSString *path = TI_debugLogPath();
    NSDictionary *attrs = path ? [[NSFileManager defaultManager] attributesOfItemAtPath:path error:nil] : nil;
    if (!attrs || [attrs fileSize] == 0) {
        TI_showToast(@"No debug log yet (enable Debug File Logging first)");
        return;
    }
    NSURL *fileURL = [NSURL fileURLWithPath:path];
    UIActivityViewController *activity = [[UIActivityViewController alloc] initWithActivityItems:@[fileURL] applicationActivities:nil];
    if (activity.popoverPresentationController) {
        UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:indexPath];
        activity.popoverPresentationController.sourceView = cell ?: self.view;
        activity.popoverPresentationController.sourceRect = cell ? cell.bounds : CGRectMake(self.view.bounds.size.width / 2.0, self.view.bounds.size.height / 2.0, 1, 1);
    }
    [self presentViewController:activity animated:YES completion:nil];
}

@end

@interface TWSleepTimerSheetViewController : UIViewController <UITextFieldDelegate>
@property (nonatomic, copy) void (^onUpdated)(void);
@property (nonatomic, assign) NSInteger selectedMinutes;
@property (nonatomic, assign) NSInteger lastSteppedMinutes;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *durationLabel;
@property (nonatomic, strong) UILabel *endTimeLabel;
@property (nonatomic, strong) UISlider *slider;
@property (nonatomic, strong) UITextField *customField;
@property (nonatomic, strong) UIButton *startButton;
@property (nonatomic, strong) UIButton *turnOffButton;
@end

@implementation TWSleepTimerSheetViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Sleep Timer";
    self.view.backgroundColor = TI_colorBackground();
    TI_applyCharcoalNavBar(self.navigationController.navigationBar);

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemClose
                                                                                           target:self
                                                                                           action:@selector(closeTapped)];

    NSInteger rem = TI_sleepTimerRemainingSeconds();
    NSInteger savedMins = [[TWImmortalSettings defaults] integerForKey:kTILastCustomSleepMins];
    if (rem > 0) {
        self.selectedMinutes = MAX(1, (rem + 59) / 60);
    } else if (savedMins > 0) {
        self.selectedMinutes = MIN(1440, savedMins);
    } else {
        self.selectedMinutes = 30;
    }
    self.lastSteppedMinutes = self.selectedMinutes;

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeOnDrag;
    [self.view addSubview:scroll];

    UIStackView *root = [[UIStackView alloc] init];
    root.axis = UILayoutConstraintAxisVertical;
    root.spacing = 14.0;
    root.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:root];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],

        [root.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:16.0],
        [root.leadingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.leadingAnchor constant:20.0],
        [root.trailingAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.trailingAnchor constant:-20.0],
        [root.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24.0]
    ]];

    // Status + Big Readout Card
    UIView *headerCard = [[UIView alloc] init];
    headerCard.backgroundColor = TI_colorSurface();
    headerCard.layer.cornerRadius = 14.0;
    headerCard.translatesAutoresizingMaskIntoConstraints = NO;

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;

    self.durationLabel = [[UILabel alloc] init];
    self.durationLabel.font = [UIFont monospacedDigitSystemFontOfSize:32.0 weight:UIFontWeightBold];
    self.durationLabel.textColor = TI_colorTextPrimary();
    self.durationLabel.textAlignment = NSTextAlignmentCenter;

    self.endTimeLabel = [[UILabel alloc] init];
    self.endTimeLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightRegular];
    self.endTimeLabel.textColor = TI_colorTextSecondary();
    self.endTimeLabel.textAlignment = NSTextAlignmentCenter;

    UIStackView *headerStack = [[UIStackView alloc] initWithArrangedSubviews:@[self.statusLabel, self.durationLabel, self.endTimeLabel]];
    headerStack.axis = UILayoutConstraintAxisVertical;
    headerStack.spacing = 4.0;
    headerStack.translatesAutoresizingMaskIntoConstraints = NO;
    [headerCard addSubview:headerStack];
    [NSLayoutConstraint activateConstraints:@[
        [headerStack.topAnchor constraintEqualToAnchor:headerCard.topAnchor constant:14.0],
        [headerStack.leadingAnchor constraintEqualToAnchor:headerCard.leadingAnchor constant:16.0],
        [headerStack.trailingAnchor constraintEqualToAnchor:headerCard.trailingAnchor constant:-16.0],
        [headerStack.bottomAnchor constraintEqualToAnchor:headerCard.bottomAnchor constant:-14.0]
    ]];
    [root addArrangedSubview:headerCard];

    // Slider
    self.slider = [[UISlider alloc] init];
    self.slider.minimumValue = 5.0f;
    self.slider.maximumValue = 180.0f;
    self.slider.minimumTrackTintColor = TI_colorPurple();
    self.slider.maximumTrackTintColor = TI_colorControl();
    [self.slider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [root addArrangedSubview:self.slider];

    // Preset chips
    UIStackView *chips = [[UIStackView alloc] init];
    chips.axis = UILayoutConstraintAxisHorizontal;
    chips.distribution = UIStackViewDistributionFillEqually;
    chips.spacing = 6.0;
    for (NSNumber *mins in @[@15, @30, @45, @60, @90, @120]) {
        UIButton *chip = [UIButton buttonWithType:UIButtonTypeSystem];
        chip.tag = mins.integerValue;
        NSString *title = [NSString stringWithFormat:@"%ldm", (long)mins.integerValue];
        [chip setTitle:title forState:UIControlStateNormal];
        chip.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
        chip.backgroundColor = TI_colorControl();
        [chip setTitleColor:TI_colorTextPrimary() forState:UIControlStateNormal];
        chip.layer.cornerRadius = 10.0;
        [chip.heightAnchor constraintEqualToConstant:34.0].active = YES;
        [chip addTarget:self action:@selector(presetTapped:) forControlEvents:UIControlEventTouchUpInside];
        [chips addArrangedSubview:chip];
    }
    [root addArrangedSubview:chips];

    // Custom minutes row
    UIView *customRow = [[UIView alloc] init];
    customRow.backgroundColor = TI_colorControl();
    customRow.layer.cornerRadius = 12.0;

    UILabel *customLbl = [[UILabel alloc] init];
    customLbl.text = @"Custom minutes";
    customLbl.textColor = TI_colorTextPrimary();
    customLbl.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    customLbl.translatesAutoresizingMaskIntoConstraints = NO;

    self.customField = [[UITextField alloc] init];
    self.customField.keyboardType = UIKeyboardTypeNumberPad;
    self.customField.textAlignment = NSTextAlignmentRight;
    self.customField.placeholder = @"e.g. 96";
    self.customField.textColor = TI_colorTextPrimary();
    self.customField.font = [UIFont monospacedDigitSystemFontOfSize:16.0 weight:UIFontWeightSemibold];
    self.customField.clearButtonMode = UITextFieldViewModeWhileEditing;
    self.customField.delegate = self;
    self.customField.translatesAutoresizingMaskIntoConstraints = NO;
    [self.customField addTarget:self action:@selector(customFieldChanged:) forControlEvents:UIControlEventEditingChanged];

    UIToolbar *kbToolbar = [[UIToolbar alloc] initWithFrame:CGRectMake(0, 0, 320, 44)];
    kbToolbar.items = @[
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemFlexibleSpace target:nil action:nil],
        [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemDone target:self action:@selector(dismissKeyboard)]
    ];
    self.customField.inputAccessoryView = kbToolbar;

    [customRow addSubview:customLbl];
    [customRow addSubview:self.customField];
    [NSLayoutConstraint activateConstraints:@[
        [customRow.heightAnchor constraintEqualToConstant:48.0],
        [customLbl.leadingAnchor constraintEqualToAnchor:customRow.leadingAnchor constant:14.0],
        [customLbl.centerYAnchor constraintEqualToAnchor:customRow.centerYAnchor],
        [self.customField.leadingAnchor constraintGreaterThanOrEqualToAnchor:customLbl.trailingAnchor constant:12.0],
        [self.customField.trailingAnchor constraintEqualToAnchor:customRow.trailingAnchor constant:-14.0],
        [self.customField.centerYAnchor constraintEqualToAnchor:customRow.centerYAnchor],
        [self.customField.widthAnchor constraintGreaterThanOrEqualToConstant:90.0]
    ]];
    [root addArrangedSubview:customRow];

    // Inline toggles card
    UIView *togglesCard = [[UIView alloc] init];
    togglesCard.backgroundColor = TI_colorSurface();
    togglesCard.layer.cornerRadius = 12.0;

    UIView *row2 = [self toggleRowWithTitle:@"Stop If Stream Ends Early" key:kTISleepStopOnStreamEnd defaultValue:YES];
#ifdef TWIMMORTAL_JAILED
    UIStackView *togglesStack = [[UIStackView alloc] initWithArrangedSubviews:@[row2]];
#else
    UIView *row1 = [self toggleRowWithTitle:@"Lock Screen When Timer Ends" key:kTISleepLockScreen defaultValue:YES];
    UIView *sep = [[UIView alloc] init];
    sep.backgroundColor = TI_colorSeparator();
    sep.translatesAutoresizingMaskIntoConstraints = NO;
    [sep.heightAnchor constraintEqualToConstant:0.5].active = YES;
    UIStackView *togglesStack = [[UIStackView alloc] initWithArrangedSubviews:@[row1, sep, row2]];
#endif
    togglesStack.axis = UILayoutConstraintAxisVertical;
    togglesStack.translatesAutoresizingMaskIntoConstraints = NO;
    [togglesCard addSubview:togglesStack];
    [NSLayoutConstraint activateConstraints:@[
        [togglesStack.topAnchor constraintEqualToAnchor:togglesCard.topAnchor],
        [togglesStack.leadingAnchor constraintEqualToAnchor:togglesCard.leadingAnchor],
        [togglesStack.trailingAnchor constraintEqualToAnchor:togglesCard.trailingAnchor],
        [togglesStack.bottomAnchor constraintEqualToAnchor:togglesCard.bottomAnchor]
    ]];
    [root addArrangedSubview:togglesCard];

    // Start button
    self.startButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.startButton.backgroundColor = TI_colorPurple();
    [self.startButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.startButton.titleLabel.font = [UIFont systemFontOfSize:16.0 weight:UIFontWeightSemibold];
    self.startButton.layer.cornerRadius = 12.0;
    [self.startButton.heightAnchor constraintEqualToConstant:48.0].active = YES;
    [self.startButton addTarget:self action:@selector(startTapped) forControlEvents:UIControlEventTouchUpInside];
    [root addArrangedSubview:self.startButton];

    // Turn Off button (only when active)
    self.turnOffButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.turnOffButton.backgroundColor = [[UIColor systemRedColor] colorWithAlphaComponent:0.14];
    [self.turnOffButton setTitleColor:[UIColor systemRedColor] forState:UIControlStateNormal];
    [self.turnOffButton setTitle:@"Turn Off Timer" forState:UIControlStateNormal];
    self.turnOffButton.titleLabel.font = [UIFont systemFontOfSize:15.5 weight:UIFontWeightSemibold];
    self.turnOffButton.layer.cornerRadius = 12.0;
    [self.turnOffButton.heightAnchor constraintEqualToConstant:44.0].active = YES;
    [self.turnOffButton addTarget:self action:@selector(turnOffTapped) forControlEvents:UIControlEventTouchUpInside];
    self.turnOffButton.hidden = (rem <= 0);
    [root addArrangedSubview:self.turnOffButton];

    [self syncUIUpdatingTextField:YES];
}

- (UIView *)toggleRowWithTitle:(NSString *)title key:(NSString *)key defaultValue:(BOOL)defaultValue {
    UIView *row = [[UIView alloc] init];
    UILabel *lbl = [[UILabel alloc] init];
    lbl.text = title;
    lbl.textColor = TI_colorTextPrimary();
    lbl.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightRegular];
    lbl.translatesAutoresizingMaskIntoConstraints = NO;

    UISwitch *sw = [[UISwitch alloc] init];
    sw.on = [TWImmortalSettings boolForKey:key defaultValue:defaultValue];
    sw.onTintColor = TI_colorPurple();
    sw.translatesAutoresizingMaskIntoConstraints = NO;
    [sw addTarget:self action:@selector(inlineSwitchToggled:) forControlEvents:UIControlEventValueChanged];
    objc_setAssociatedObject(sw, "TI_PREF_KEY", key, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    [row addSubview:lbl];
    [row addSubview:sw];
    [NSLayoutConstraint activateConstraints:@[
        [row.heightAnchor constraintEqualToConstant:46.0],
        [lbl.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:14.0],
        [lbl.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [lbl.trailingAnchor constraintLessThanOrEqualToAnchor:sw.leadingAnchor constant:-10.0],
        [sw.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-14.0],
        [sw.centerYAnchor constraintEqualToAnchor:row.centerYAnchor]
    ]];
    return row;
}

- (void)inlineSwitchToggled:(UISwitch *)sender {
    NSString *key = objc_getAssociatedObject(sender, "TI_PREF_KEY");
    if (key) {
        [TWImmortalSettings setBool:sender.isOn forKey:key];
    }
}

- (void)syncUIUpdatingTextField:(BOOL)updateTextField {
    NSInteger mins = MAX(1, MIN(1440, self.selectedMinutes));
    self.selectedMinutes = mins;

    NSInteger rem = TI_sleepTimerRemainingSeconds();
    if (rem > 0) {
        self.statusLabel.text = [NSString stringWithFormat:@"ACTIVE: %ldm LEFT", (long)((rem + 59) / 60)];
        self.statusLabel.textColor = TI_colorPurple();
    } else {
        self.statusLabel.text = @"TIMER OFF";
        self.statusLabel.textColor = TI_colorTextSecondary();
    }

    if (mins >= 60 && (mins % 60) == 0) {
        NSInteger hrs = mins / 60;
        self.durationLabel.text = [NSString stringWithFormat:@"%ld %@", (long)hrs, hrs == 1 ? @"hr" : @"hrs"];
    } else if (mins >= 60) {
        self.durationLabel.text = [NSString stringWithFormat:@"%ldh %ldm", (long)(mins / 60), (long)(mins % 60)];
    } else {
        self.durationLabel.text = [NSString stringWithFormat:@"%ld min", (long)mins];
    }

    NSDate *endDate = [NSDate dateWithTimeIntervalSinceNow:(NSTimeInterval)(mins * 60)];
    static NSDateFormatter *fmt = nil;
    static dispatch_once_t fmtOnce;
    dispatch_once(&fmtOnce, ^{
        fmt = [[NSDateFormatter alloc] init];
        fmt.timeStyle = NSDateFormatterShortStyle;
        fmt.dateStyle = NSDateFormatterNoStyle;
    });
    self.endTimeLabel.text = [NSString stringWithFormat:@"Stops at %@", [fmt stringFromDate:endDate]];

    self.slider.value = (float)MIN(180, MAX(5, mins));
    if (updateTextField) {
        self.customField.text = [NSString stringWithFormat:@"%ld", (long)mins];
    }
    [self.startButton setTitle:[NSString stringWithFormat:@"Start Timer (%ldm)", (long)mins] forState:UIControlStateNormal];
}

- (void)sliderChanged:(UISlider *)sender {
    NSInteger snapped = (NSInteger)(roundf(sender.value / 5.0f) * 5.0f);
    snapped = MAX(5, MIN(180, snapped));
    sender.value = (float)snapped;
    if (snapped != self.lastSteppedMinutes) {
        self.lastSteppedMinutes = snapped;
        UIImpactFeedbackGenerator *fb = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        [fb impactOccurred];
    }
    self.selectedMinutes = snapped;
    [self syncUIUpdatingTextField:YES];
}

- (void)presetTapped:(UIButton *)sender {
    self.selectedMinutes = sender.tag;
    self.lastSteppedMinutes = sender.tag;
    UIImpactFeedbackGenerator *fb = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [fb impactOccurred];
    [self syncUIUpdatingTextField:YES];
}

- (void)customFieldChanged:(UITextField *)field {
    NSInteger val = [field.text integerValue];
    if (val > 0) {
        self.selectedMinutes = MIN(1440, val);
        [self syncUIUpdatingTextField:NO];
    }
}

- (void)dismissKeyboard {
    [self.view endEditing:YES];
}

- (void)startTapped {
    NSInteger typed = [self.customField.text integerValue];
    NSInteger mins = (typed > 0) ? MIN(1440, typed) : self.selectedMinutes;
    if (mins < 1) mins = 1;
    [[TWImmortalSettings defaults] setInteger:mins forKey:kTILastCustomSleepMins];
    [[TWImmortalSettings defaults] synchronize];
    TI_setSleepTimerMinutes(mins);
    TI_showToast([NSString stringWithFormat:@"Sleep timer set for %ldm", (long)mins]);
    void (^cb)(void) = self.onUpdated;
    [self dismissViewControllerAnimated:YES completion:^{
        if (cb) cb();
    }];
}

- (void)turnOffTapped {
    TI_setSleepTimerMinutes(0);
    TI_showToast(@"Sleep timer turned off");
    void (^cb)(void) = self.onUpdated;
    [self dismissViewControllerAnimated:YES completion:^{
        if (cb) cb();
    }];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end

void TI_presentSleepTimerSheetFromViewController(UIViewController *presenter, void (^onUpdated)(void)) {
    if (!presenter) return;
    TWSleepTimerSheetViewController *vc = [[TWSleepTimerSheetViewController alloc] init];
    vc.onUpdated = onUpdated;
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    if (@available(iOS 15.0, *)) {
        UISheetPresentationController *sheet = nav.sheetPresentationController;
        if (sheet) {
            sheet.detents = @[
                [UISheetPresentationControllerDetent mediumDetent],
                [UISheetPresentationControllerDetent largeDetent]
            ];
            sheet.prefersGrabberVisible = YES;
            sheet.prefersScrollingExpandsWhenScrolledToEdge = YES;
        }
    }
    [presenter presentViewController:nav animated:YES completion:nil];
}
