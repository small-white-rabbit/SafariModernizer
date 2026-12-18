# Changelog

## 2.0.1 (2026-12-18)

Brings in upstream 2.0.0 (new Settings pane, iOS 16 and 17 support, claude.ai and x.com fixes) while keeping the iOS 15 crash fixes.

- Kept the iOS 15 startup crash fix from 1.0.2 for the new code: both `SMCSSHandler` and the new native gesture helper `SMHoldHandler` are created at runtime with `objc_allocateClassPair()`, and their state lives in file-static variables. `Tweak.x` still emits no compile-time Objective-C class.
- Fixed Settings > SafariModernizer crashing on iOS 15: the preference bundle's classes (`SMBaseController`, `SMRootListController`, `SMSitesController`, `SMDotGrid`, `SMBannerView`) had the same unsigned `isa`/`superclass` pointers in the arm64e slice, so Preferences died in `readClass()` while loading the bundle. They are now created at runtime too, and the bundle no longer has an `__objc_classlist` entry.
- `tweak/prefs/Makefile` fails the build if an `@implementation` is added to the Settings pane, and the GitHub Actions workflow checks the preference bundle as well as the tweak dylib for compile-time Objective-C classes.
- The Settings bundle no longer links `-framework Preferences` (that binary is not in the public SDK or a stock Theos install, which made the build fail with `ld: framework 'Preferences' not found`). `PSListController` and `PSSpecifier` are looked up with `objc_getClass()` at runtime instead.
- Includes everything from 2.0.0 below.

## 2.0.0

A full rework: a new modern Settings pane, support for iOS 15, 16 and 17, and big fixes for claude.ai and x.com.

* New Settings look: dark banner header, card-style sections and a single mint accent (light and dark mode).
* iOS 17 and iOS 16 support. The page scripts now check what your Safari already supports and only fix what is missing, so pages keep their own modern styles. iOS 16 and 17 use a smaller polyfill bundle, and the Safari 15 security-policy workarounds (nonces, strict-dynamic) only run on iOS 15.
* New Settings pane (Settings > SafariModernizer): enable switch, default mode, browser ID choices (Modern, Safari 26, real, custom; phone or desktop), per-browser switches, per-fix switches, log options, freeze and crash protection, reset and clear-cache buttons.
* New **My sites** list with an "Only my sites" mode: modernize just the sites you add; everything else gets Safari's own ID and no fixes. Subdomains are included automatically.
* Crash protection: if an app crashes right after launch twice in a row, the tweak stays out of it until turned back on in Settings.
* New app icon and Settings icon.
* **claude.ai now works on iOS 15**: no more "Couldn't load some features" banner, and chats, old chats and projects open and send. Google sign-in works too.
* **x.com now shows its bottom bar and compose button**, and starts without errors. It checked the screen width in a way Safari 15 can't read, so it never drew them.
* ChatGPT: fixed the broken header and shortcuts.
* Faster loading of pages the tweak has to rewrite: it remembers which files Safari 15 can't read, sets rewritten files up in parallel and in the background, and no longer redoes finished color work.
* Page log (two-finger hold, or shake the phone): lines now have time stamps and show the requests the page makes, which makes problems much easier to find.
* More modern web features work on Safari 15, such as `reportError`, `Array.fromAsync` and private-field `??=`.

## 1.0.2 (2026-11-26)

- Fixed Safari crashing on launch on iOS 15 with Dopamine roothide (issue #1). The crash was in `libobjc`'s `readClass()` before `main()`: on arm64e the open-source linker leaves the `isa`/`superclass` pointers of a compile-time Objective-C class unsigned, so pointer authentication fails with `EXC_BAD_ACCESS`/`SIGBUS` while dyld maps the tweak. `SMCSSHandler` is now created at runtime with `objc_allocateClassPair()` and its state lives in file-static variables, so the dylib no longer has an `__objc_classlist` entry. Behaviour is unchanged.
- The Makefile now fails the build if `Tweak.x` declares a compile-time Objective-C class, so this cannot come back.

## 1.0.1 (2026-10-02)

* Install is now limited to iOS 15. On iOS 16, 1.0.0 made Safari crash on launch, so package managers will no longer offer it there. iOS 16 support may come later.
* Works in other browser apps too: iCab, Firefox, Chrome, Brave, Edge and DuckDuckGo
* iCab opens again (its own screen uses code Safari 15 can't read; the tweak now fixes it)
* Calendly booking pages load instead of staying white
* loadout.tf loads with its full layout and 3D view
* Scripts Safari 15 can't read are now fixed even when they come from another site or are very large, and the fixed copy runs once, at the right point in page loading
* Added support for: slots filled from code, offscreen canvas, site file storage (`navigator.storage`), and style sheets added with `adoptedStyleSheets.push()`
* The tweak's page log is also written to the phone's system log, for debugging browsers other than Safari

## 1.0.0 (2026-10-02)

First public release.

* Modern JavaScript and web features added to every page in Safari on iOS 15
* Modern CSS rewritten for Safari 15: cascade layers, nesting, `oklch()`, `color-mix()`, light/dark colors, `:has()`, `svh`/`dvh` units, anchor positioning, container queries
* Sites using import maps run through a built-in module loader, including webpack chunk loading (GitHub)
* Workarounds for Safari 15 security-policy bugs, limited to scripts the site itself approved
* Identifies as Safari 18.6, with a per-site switch back to Safari's real ID
* Per-site modes and a log panel (two-finger hold, or `#smdebug`)
* Freeze protection
* Packages for rootless, roothide and rootful jailbreaks
