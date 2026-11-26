Fixes the Safari startup crash on Dopamine roothide with iOS 15 (issue #1).

What's new
- Safari no longer crashes immediately on launch right after installing on Dopamine roothide
- The tweak creates its handler at runtime instead of declaring a compile-time Objective-C class, so the arm64e slice loads cleanly on iOS 15
- Page fixes, per-site settings, the cache and the log panel are unchanged

If Safari still crashes on launch, you are on 1.0.1 or older - install 1.0.2 and respring.

Which file to install
- Rootless (Dopamine, palera1n rootless): iphoneos-arm64.deb
- Roothide (Dopamine roothide): iphoneos-arm64e.deb
- Rootful (checkra1n, palera1n rootful): iphoneos-arm.deb

Open the file in Sileo, Zebra or Filza, install it, then respring.

Known limits
- iOS 16 and newer are not supported yet. The package only installs on iOS 15; if you have 1.0.0 installed on iOS 16, remove it.
- Some sign-in pages (for example "Continue with Google" on other sites) use anti-bot checks that don't pass on iOS 15. Use another sign-in method there.
- Very heavy web apps can load slower than on a newer iPhone.

Found a broken site? Open an issue with the page address, the log from the panel (tap Copy), your iOS version and jailbreak.
