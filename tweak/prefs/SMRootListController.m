// Settings pane for SafariModernizer (Settings > SafariModernizer).
// Everything is stored in the com.t4mag0.safarimodernizer preference domain;
// the tweak (Tweak.x) reads it at launch and again after each change.
//
// IMPORTANT — do NOT add a compile-time Objective-C class (@implementation)
// to this bundle. On iOS 15 arm64e the Theos linker can leave the
// isa/superclass pointers of a static class unsigned, and libobjc's
// readClass() then kills Preferences while it loads the bundle (the same
// crash as Tweak.x / issue #1 and #3). SMBaseController, SMRootListController
// and SMSitesController are therefore created at runtime with
// objc_allocateClassPair(); the Makefile fails the build if an
// @implementation is added here.
#import <UIKit/UIKit.h>
#import <Preferences/PSSpecifier.h>
#import <objc/runtime.h>
#import "SMRootListController.h"
#import "SMStyle.h"
#import "version.h"
#import "smstate.h"

// Casting a function pointer through void * keeps -Wcast-function-type quiet.
#define SM_IMP (IMP)(void *)

// PSListController and PSSpecifier come from the Preferences framework, which
// exists inside the Preferences app but not as a linkable framework in the
// public SDK / a stock Theos install (only its headers are available). Looking
// the classes up by name at runtime avoids a link-time -framework Preferences
// dependency; they are always loaded by the host app that loads this bundle.
static Class SMPSListControllerClass(void) {
    return objc_getClass("PSListController");
}

static Class SMPSSpecifierClass(void) {
    return objc_getClass("PSSpecifier");
}

static id SMCallClassMethod1(Class cls, SEL sel, id a1) {
    if (!cls) return nil;
    Method m = class_getClassMethod(cls, sel);
    if (!m) return nil;
    IMP imp = method_getImplementation(m);
    return ((id (*)(id, SEL, id))(void *)imp)(cls, sel, a1);
}

static PSSpecifier *SMPSSpecifierMake(NSString *name, id target, SEL set, SEL get, Class detail, NSInteger cell, Class edit) {
    Class cls = SMPSSpecifierClass();
    if (!cls) return nil;
    SEL sel = @selector(preferenceSpecifierNamed:target:set:get:detail:cell:edit:);
    Method m = class_getClassMethod(cls, sel);
    if (!m) return nil;
    IMP imp = method_getImplementation(m);
    return ((id (*)(id, SEL, id, id, SEL, SEL, id, NSInteger, id))(void *)imp)(cls, sel, name, target, set, get, detail, cell, edit);
}

static void SMPost(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFSTR(SM_NOTIFY_PREFS), NULL, NULL, YES);
}

static id SMGet(NSString *key) {
    CFPreferencesAppSynchronize(CFSTR(SM_DOMAIN));
    return (__bridge_transfer id)CFPreferencesCopyAppValue((__bridge CFStringRef)key, CFSTR(SM_DOMAIN));
}

// Browsers can't read another app's settings (sandbox), but each can always read
// its own. So every setting is also written into each browser's own preference
// domain, as "SM.<key>", where the tweak looks first.
static NSArray<NSString *> *SMBrowserDomains(void) {
    return @[ @"com.apple.mobilesafari", @"com.apple.SafariViewService", @"com.visionnova.icab.mobileapp",
              @"org.mozilla.ios.Firefox", @"com.google.chrome.ios", @"com.brave.ios.browser",
              @"com.microsoft.msedge", @"com.duckduckgo.mobile.ios" ];
}

static void SMMirror(NSString *key, id value) {
    NSString *k = [@"SM." stringByAppendingString:key];
    for (NSString *d in SMBrowserDomains()) {
        CFPreferencesSetAppValue((__bridge CFStringRef)k, (__bridge CFPropertyListRef)value, (__bridge CFStringRef)d);
        CFPreferencesAppSynchronize((__bridge CFStringRef)d);
    }
}

// Publish the main switches through the notification service (see smstate.h)
static void SMPublishState(void) {
    CFPreferencesAppSynchronize(CFSTR(SM_DOMAIN));
    NSMutableDictionary *p = [NSMutableDictionary dictionary];
    for (NSString *k in [SMStateBoolKeys() arrayByAddingObjectsFromArray:@[ @"siteScope", @"uaMode", @"uaDevice", @"defaultMode" ]]) {
        id v = (__bridge_transfer id)CFPreferencesCopyAppValue((__bridge CFStringRef)k, CFSTR(SM_DOMAIN));
        if (v) p[k] = v;
    }
    // Keep the registration for as long as Settings runs: the notification service
    // drops a name's state when its last registration goes away
    static int tok = -1;
    if (tok < 0 && notify_register_check(SM_STATE_NAME, &tok) != NOTIFY_STATUS_OK) tok = -1;
    if (tok >= 0) {
        notify_set_state(tok, SMPackState(p));
        notify_post(SM_STATE_NAME);
    }
}

static void SMSet(NSString *key, id value) {
    CFPreferencesSetAppValue((__bridge CFStringRef)key, (__bridge CFPropertyListRef)value, CFSTR(SM_DOMAIN));
    CFPreferencesAppSynchronize(CFSTR(SM_DOMAIN));
    SMMirror(key, value);
    SMPublishState();
}

// Copy everything already saved into the browsers' domains (settings made before this existed)
static void SMMirrorAll(void) {
    SMPublishState();
    SMMirror(@"v", @SM_VERSION_STR);   // always present, so a browser can tell the link works
    CFArrayRef keys = CFPreferencesCopyKeyList(CFSTR(SM_DOMAIN), kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    if (!keys) return;
    for (NSString *k in (__bridge NSArray *)keys) {
        id v = SMGet(k);
        if (v) SMMirror(k, v);
    }
    CFRelease(keys);
}

// "https://www.Example.com/path" -> "www.example.com"; nil if it isn't a host name
static NSString *SMCleanHost(NSString *input) {
    NSString *s = [[input stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] lowercaseString];
    NSRange r = [s rangeOfString:@"://"];
    if (r.location != NSNotFound) s = [s substringFromIndex:NSMaxRange(r)];
    for (NSString *sep in @[ @"/", @"?", @"#" ]) { r = [s rangeOfString:sep]; if (r.location != NSNotFound) s = [s substringToIndex:r.location]; }
    r = [s rangeOfString:@"@"]; if (r.location != NSNotFound) s = [s substringFromIndex:NSMaxRange(r)];
    r = [s rangeOfString:@":"]; if (r.location != NSNotFound) s = [s substringToIndex:r.location];
    while ([s hasPrefix:@"."]) s = [s substringFromIndex:1];
    while ([s hasSuffix:@"."]) s = [s substringToIndex:s.length - 1];
    if (!s.length || [s rangeOfString:@"."].location == NSNotFound) return nil;
    NSCharacterSet *bad = [[NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyz0123456789-._"] invertedSet];
    return [s rangeOfCharacterFromSet:bad].location == NSNotFound ? s : nil;
}

#pragma mark - Runtime-created controllers

static Class gSMBaseClass;

static void SMCallSuperVoid0(id self, Class supercls, SEL sel) {
    IMP imp = class_getMethodImplementation(supercls, sel);
    if (imp) ((void (*)(id, SEL))(void *)imp)(self, sel);
}

static void SMCallSuperVoidB(id self, Class supercls, SEL sel, BOOL flag) {
    IMP imp = class_getMethodImplementation(supercls, sel);
    if (imp) ((void (*)(id, SEL, BOOL))(void *)imp)(self, sel, flag);
}

#pragma mark Shared look (SMBaseController)

static NSInteger SMBaseTableViewStyle(id self, SEL _cmd) {
    (void)self; (void)_cmd;
    return UITableViewStyleInsetGrouped;
}

static void SMBaseViewDidLoad(id self, SEL _cmd) {
    SMCallSuperVoid0(self, SMPSListControllerClass(), _cmd);
    PSListController *me = (PSListController *)self;
    me.table.backgroundColor = SMPageColor();
    me.table.separatorColor = SMEdgeColor();
    me.view.tintColor = SMAccent();
}

static void SMBaseViewWillAppear(id self, SEL _cmd, BOOL animated) {
    SMCallSuperVoidB(self, SMPSListControllerClass(), _cmd, animated);
    UIViewController *me = (UIViewController *)self;
    me.navigationController.navigationBar.tintColor = SMAccent();
    me.view.tintColor = SMAccent();
}

static void SMBaseViewWillDisappear(id self, SEL _cmd, BOOL animated) {
    SMCallSuperVoidB(self, SMPSListControllerClass(), _cmd, animated);
    UIViewController *me = (UIViewController *)self;
    me.navigationController.navigationBar.tintColor = nil;
}

static UITableViewCell *SMBaseCellForRow(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    IMP imp = class_getMethodImplementation(SMPSListControllerClass(), _cmd);
    if (!imp) return nil;
    UITableViewCell *cell = ((UITableViewCell *(*)(id, SEL, UITableView *, NSIndexPath *))(void *)imp)(self, _cmd, tv, ip);
    if (!cell) return nil;
    cell.backgroundColor = SMCardColor();
    cell.tintColor = SMAccent();
    SEL ctl = NSSelectorFromString(@"control");
    if ([cell respondsToSelector:ctl]) {
        id c = [cell valueForKey:@"control"];
        if ([c isKindOfClass:[UISwitch class]]) ((UISwitch *)c).onTintColor = SMAccent();
    }
    PSListController *me = (PSListController *)self;
    PSSpecifier *sp = [me specifierAtIndexPath:ip];
    if (sp.cellType == PSButtonCell) cell.textLabel.textColor = SMAccent();
    cell.detailTextLabel.textColor = SMSubColor();
    return cell;
}

static void SMBaseWillDisplayHeader(id self, SEL _cmd, UITableView *tv, UIView *v, NSInteger sec) {
    (void)self; (void)_cmd; (void)tv; (void)sec;
    if ([v isKindOfClass:[UITableViewHeaderFooterView class]]) {
        UITableViewHeaderFooterView *hv = (UITableViewHeaderFooterView *)v;
        hv.textLabel.textColor = SMSubColor();
        hv.textLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
    }
}

#pragma mark Main page (SMRootListController)

static const void *kSMRootBannerKey = &kSMRootBannerKey;
static const void *kSMRootReadyKey = &kSMRootReadyKey;

static BOOL SMRootReady(id self) {
    NSNumber *n = objc_getAssociatedObject(self, kSMRootReadyKey);
    return n.boolValue;
}

static void SMRootViewWillAppear(id self, SEL _cmd, BOOL animated) {
    objc_setAssociatedObject(self, kSMRootReadyKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    SMCallSuperVoidB(self, gSMBaseClass, _cmd, animated);
}

static void SMRootViewDidAppear(id self, SEL _cmd, BOOL animated) {
    SMCallSuperVoidB(self, gSMBaseClass, _cmd, animated);
    // NO while the pane is opening: Settings may replay the last tapped row then
    __weak id weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.8 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        id s = weakSelf;
        if (s) objc_setAssociatedObject(s, kSMRootReadyKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
    PSListController *me = (PSListController *)self;
    NSIndexPath *sel = me.table.indexPathForSelectedRow;
    if (sel) [me.table deselectRowAtIndexPath:sel animated:NO];
}

static NSArray *SMRootSpecifiers(id self, SEL _cmd) {
    (void)_cmd;
    NSArray *cur = [self valueForKey:@"_specifiers"];
    if (!cur) {
        cur = [(PSListController *)self loadSpecifiersFromPlistName:@"Root" target:self];
        [self setValue:cur forKey:@"_specifiers"];
    }
    return cur;
}

static void SMRootViewDidLoad(id self, SEL _cmd) {
    SMCallSuperVoid0(self, gSMBaseClass, _cmd);
    PSListController *me = (PSListController *)self;
    me.title = @"SafariModernizer";
    SMMirrorAll();
    SMPost();
    Class bannerCls = SMBannerViewClass();
    UIView *banner = bannerCls ? [[bannerCls alloc] init] : nil;
    if (banner) {
        SMBannerConfigure(banner, CGRectMake(0, 0, me.view.bounds.size.width, 276));
        objc_setAssociatedObject(self, kSMRootBannerKey, banner, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        me.table.tableHeaderView = banner;
    }
}

static void SMRootViewDidLayoutSubviews(id self, SEL _cmd) {
    SMCallSuperVoid0(self, gSMBaseClass, _cmd);
    PSListController *me = (PSListController *)self;
    UIView *banner = objc_getAssociatedObject(self, kSMRootBannerKey);
    CGFloat w = me.table.bounds.size.width;
    if (banner && fabs(banner.frame.size.width - w) > 0.5) {
        banner.frame = CGRectMake(0, 0, w, SMBannerHeightForWidth(w));
        me.table.tableHeaderView = banner;   // re-assign so the table re-measures it
    }
}

// "Custom ID" is only shown for the Custom choice; the others hide it
static id SMRootReadPreference(id self, SEL _cmd, PSSpecifier *spec) {
    (void)self; (void)_cmd;
    NSDictionary *props = spec.properties;
    NSString *key = props[@"key"];
    if ([key isEqual:@"__version"]) return @SM_VERSION_STR;
    id v = SMGet(key);
    return v ?: props[@"default"];
}

static void SMRootSetPreference(id self, SEL _cmd, id value, PSSpecifier *spec) {
    (void)self; (void)_cmd;
    SMSet(spec.properties[@"key"], value);
    SMPost();
}

static NSNumber *SMToken(void) { return @((long long)([NSDate date].timeIntervalSince1970 * 1000)); }

static void SMConfirm(id self, NSString *title, NSString *msg, void (^go)(void)) {
    if (!SMRootReady(self)) return;   // not a real tap
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:msg preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x) { (void)x; go(); }]];
    [(UIViewController *)self presentViewController:a animated:YES completion:nil];
}

static void SMRootResetSites(id self, SEL _cmd) {
    (void)_cmd;
    SMConfirm(self, @"Reset all site settings?", @"Every site goes back to the default mode and browser ID. Your \"My sites\" list stays.",
              ^{ SMSet(@"resetSitesToken", SMToken()); SMPost(); });
}

static void SMRootClearCache(id self, SEL _cmd) {
    (void)_cmd;
    SMConfirm(self, @"Clear saved rewrites?", @"Fixed copies of stylesheets and scripts are made again as you browse.",
              ^{ SMSet(@"clearCacheToken", SMToken()); SMPost(); });
}

static void SMRootTurnBackOn(id self, SEL _cmd) {
    (void)_cmd;
    if (!SMRootReady(self)) return;
    SMSet(@"crashGuardToken", SMToken());
    SMPost();
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Turned back on" message:@"Reopen the apps that had stopped using the tweak." preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [(UIViewController *)self presentViewController:a animated:YES completion:nil];
}

#pragma mark My sites (SMSitesController)

static const void *kSMSitesArrayKey = &kSMSitesArrayKey;

static NSMutableArray *SMSitesLoad(void) {
    id v = SMGet(@"sites");
    return [v isKindOfClass:[NSArray class]] ? [v mutableCopy] : [NSMutableArray array];
}

static NSMutableArray *SMSitesArray(id self) {
    NSMutableArray *arr = objc_getAssociatedObject(self, kSMSitesArrayKey);
    if (!arr) {
        arr = SMSitesLoad();
        objc_setAssociatedObject(self, kSMSitesArrayKey, arr, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return arr;
}

static void SMSitesSave(id self) {
    SMSet(@"sites", [SMSitesArray(self) copy]);
    SMPost();
}

static void SMSitesReload(id self) {
    [self setValue:nil forKey:@"_specifiers"];
    [(PSListController *)self reloadSpecifiers];
}

static NSArray *SMSitesSpecifiers(id self, SEL _cmd) {
    (void)_cmd;
    NSArray *cur = [self valueForKey:@"_specifiers"];
    if (cur) return cur;
    NSMutableArray *sites = SMSitesLoad();
    objc_setAssociatedObject(self, kSMSitesArrayKey, sites, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableArray *list = [NSMutableArray array];
    PSSpecifier *head = SMCallClassMethod1(SMPSSpecifierClass(), @selector(groupSpecifierWithName:), @"Sites to modernize");
    [head setProperty:(sites.count
        ? @"Only used when \"Apply to\" is set to \"Only my sites\". An entry such as example.com also covers www.example.com and its other subdomains. Swipe to remove."
        : @"No sites yet. Tap + to add one, for example reddit.com. Only used when \"Apply to\" is set to \"Only my sites\".")
        forKey:@"footerText"];
    [list addObject:head];
    for (NSString *s in sites) {
        PSSpecifier *sp = SMPSSpecifierMake(s, self, NULL, NULL, Nil, PSStaticTextCell, Nil);
        [sp setProperty:s forKey:@"site"];
        [list addObject:sp];
    }
    [self setValue:list forKey:@"_specifiers"];
    return list;
}

static void SMSitesViewDidLoad(id self, SEL _cmd) {
    SMCallSuperVoid0(self, gSMBaseClass, _cmd);
    PSListController *me = (PSListController *)self;
    me.title = @"My sites";
    me.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemAdd target:self action:@selector(addSite)];
}

static void SMSitesAddSite(id self, SEL _cmd) {
    (void)_cmd;
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Add a site" message:@"Type the site's address, such as reddit.com" preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *t) {
        t.placeholder = @"example.com";
        t.keyboardType = UIKeyboardTypeURL;
        t.autocapitalizationType = UITextAutocapitalizationTypeNone;
        t.autocorrectionType = UITextAutocorrectionTypeNo;
        t.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    __weak id weakSelf = self;
    __weak UIAlertController *wa = a;
    [a addAction:[UIAlertAction actionWithTitle:@"Add" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x) {
        (void)x;
        id strongSelf = weakSelf;
        if (!strongSelf) return;
        NSString *raw = wa.textFields.firstObject.text;
        NSString *host = SMCleanHost(raw ?: @"");
        if (!host) {
            UIAlertController *e = [UIAlertController alertControllerWithTitle:@"Not a site address" message:@"Use a name like example.com" preferredStyle:UIAlertControllerStyleAlert];
            [e addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
            [(UIViewController *)strongSelf presentViewController:e animated:YES completion:nil];
            return;
        }
        NSMutableArray *sites = SMSitesArray(strongSelf);
        if (![sites containsObject:host]) {
            [sites addObject:host];
            [sites sortUsingSelector:@selector(compare:)];
            SMSitesSave(strongSelf);
        }
        SMSitesReload(strongSelf);
    }]];
    [(UIViewController *)self presentViewController:a animated:YES completion:nil];
}

static BOOL SMSitesCanEdit(id self, SEL _cmd, UITableView *tv, NSIndexPath *ip) {
    (void)_cmd; (void)tv;
    PSListController *me = (PSListController *)self;
    PSSpecifier *sp = [me specifierAtIndexPath:ip];
    return sp.properties[@"site"] != nil;
}

static void SMSitesCommit(id self, SEL _cmd, UITableView *tv, UITableViewCellEditingStyle style, NSIndexPath *ip) {
    (void)tv; (void)_cmd;
    if (style != UITableViewCellEditingStyleDelete) return;
    PSListController *me = (PSListController *)self;
    PSSpecifier *sp = [me specifierAtIndexPath:ip];
    NSString *site = sp.properties[@"site"];
    if (!site) return;
    [SMSitesArray(self) removeObject:site];
    SMSitesSave(self);
    SMSitesReload(self);
}

#pragma mark - Class registration

__attribute__((constructor)) static void SMRegisterPrefsClasses(void) {
    SMRegisterStyleClasses();

    Class psBase = SMPSListControllerClass();
    if (!psBase) return;
    Class base = objc_allocateClassPair(psBase, "SMBaseController", 0);
    if (!base) return;
    class_addMethod(base, @selector(tableViewStyle), SM_IMP SMBaseTableViewStyle, "q@:");
    class_addMethod(base, @selector(viewDidLoad), SM_IMP SMBaseViewDidLoad, "v@:");
    class_addMethod(base, @selector(viewWillAppear:), SM_IMP SMBaseViewWillAppear, "v@:B");
    class_addMethod(base, @selector(viewWillDisappear:), SM_IMP SMBaseViewWillDisappear, "v@:B");
    class_addMethod(base, @selector(tableView:cellForRowAtIndexPath:), SM_IMP SMBaseCellForRow, "@@:@@");
    class_addMethod(base, @selector(tableView:willDisplayHeaderView:forSection:), SM_IMP SMBaseWillDisplayHeader, "v@:@@q");
    objc_registerClassPair(base);
    gSMBaseClass = base;

    Class root = objc_allocateClassPair(base, "SMRootListController", 0);
    if (root) {
        class_addMethod(root, @selector(viewWillAppear:), SM_IMP SMRootViewWillAppear, "v@:B");
        class_addMethod(root, @selector(viewDidAppear:), SM_IMP SMRootViewDidAppear, "v@:B");
        class_addMethod(root, @selector(specifiers), SM_IMP SMRootSpecifiers, "@@:");
        class_addMethod(root, @selector(viewDidLoad), SM_IMP SMRootViewDidLoad, "v@:");
        class_addMethod(root, @selector(viewDidLayoutSubviews), SM_IMP SMRootViewDidLayoutSubviews, "v@:");
        class_addMethod(root, @selector(readPreferenceValue:), SM_IMP SMRootReadPreference, "@@:@");
        class_addMethod(root, @selector(setPreferenceValue:specifier:), SM_IMP SMRootSetPreference, "v@:@@");
        class_addMethod(root, @selector(resetSites), SM_IMP SMRootResetSites, "v@:");
        class_addMethod(root, @selector(clearCache), SM_IMP SMRootClearCache, "v@:");
        class_addMethod(root, @selector(turnBackOn), SM_IMP SMRootTurnBackOn, "v@:");
        objc_registerClassPair(root);
    }

    Class sites = objc_allocateClassPair(base, "SMSitesController", 0);
    if (sites) {
        class_addMethod(sites, @selector(specifiers), SM_IMP SMSitesSpecifiers, "@@:");
        class_addMethod(sites, @selector(viewDidLoad), SM_IMP SMSitesViewDidLoad, "v@:");
        class_addMethod(sites, @selector(addSite), SM_IMP SMSitesAddSite, "v@:");
        class_addMethod(sites, @selector(tableView:canEditRowAtIndexPath:), SM_IMP SMSitesCanEdit, "B@:@@");
        class_addMethod(sites, @selector(tableView:commitEditingStyle:forRowAtIndexPath:), SM_IMP SMSitesCommit, "v@:@q@@");
        objc_registerClassPair(sites);
    }
}
