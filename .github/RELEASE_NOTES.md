SafariModernizer 2.0.1: upstream 2.0.0 (Settings pane, iOS 16/17 support, claude.ai and x.com fixes) with the iOS 15 crash fixes kept.

What's new in 2.0.0
- New Settings pane (Settings > SafariModernizer): enable switch, default mode, browser ID (Modern, Safari 26, real, custom; phone or desktop), per-browser and per-fix switches, log options, freeze and crash protection, reset and clear-cache buttons, and a "My sites" list with an "Only my sites" mode
- iOS 16 and iOS 17 support; the page scripts only fix what Safari is missing
- claude.ai works on iOS 15 (chats, old chats, projects and Google sign-in)
- x.com shows its bottom bar and compose button; ChatGPT header and shortcuts fixed
- Faster loading of pages that need rewriting; richer page log

iOS 15 crash fixes kept in 2.0.1
- Safari startup crash on Dopamine roothide (issue #1): both the message handler and the new two-finger-hold gesture helper are created at runtime, so the arm64e slice has no compile-time Objective-C class
- Settings > SafariModernizer crash on iOS 15: the Settings pane's controllers and views are created at runtime as well, so the bundle also loads cleanly on iOS 15 arm64e

Which file to install
- Rootless (Dopamine, palera1n rootless): iphoneos-arm64.deb
- Roothide (Dopamine roothide): iphoneos-arm64e.deb
- Rootful (checkra1n, palera1n rootful): iphoneos-arm.deb

Open the file in Sileo, Zebra or Filza, install it, then respring.

Found a broken site? Open an issue with the page address, the log from the panel (tap Copy), your iOS version and jailbreak.
