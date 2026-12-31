# Alliance Guardian

Alliance Guardian is an Arabic-first companion for Alliance Travel, with a Flutter mobile app (Android/iOS) and an installable web PWA.

## Current GPS-first prototype
- Pilgrim and Guide roles.
- GPS location capture in the mobile app.
- Local storage of the last known coordinates on the phone.
- Share last location or open an SMS help request.
- Web PWA stores its app shell and last location for offline reopening after the first online visit.
- Bluetooth code and Bluetooth dependencies have been removed from the mobile app.
- 30 metres remains the requested alert threshold, not a verified measurement in this prototype.

## Critical limits
The current prototype does not yet synchronize two different phones and does not issue automatic 30 m separation alerts. A phone can determine only its own GPS position. Comparing the Guide and Pilgrim positions requires a communication path. Live group tracking and automatic alerts need a secured realtime backend, opt-in location permissions, authenticated group membership, expiry rules, and notification delivery.

Offline mode currently means the app interface and the last known location remain available locally. A user can manually share the last coordinates by SMS if cellular SMS service is available. It does not provide live remote tracking or automatic remote alerts with no internet and no other communication channel.

GPS accuracy varies with buildings, crowds, device and satellite visibility. The 30 m target cannot be guaranteed as a precise boundary. Do not use this prototype as the only pilgrim-safety mechanism.

## Web companion
The PWA files are under guardian-web/. If GitHub Pages serves the repository root, the intended URL is:
https://omraalliance-lgtm.github.io/alliance/guardian-web/

The PWA is static and offline-first. A generated group code is currently local-only and is not a secure or synchronized group invitation.

## Android
GitHub Actions builds a debug APK artifact. It is a test build, not a Play Store release.

## iOS
GitHub Actions validates compilation without code signing. Installing on an iPhone still requires Apple signing and a supported distribution method. A Windows-only workflow cannot perform Xcode device deployment.

## Developer checks
From alliance-guardian/:
- flutter pub get
- flutter analyze
- flutter test

## Privacy and safety
Location is sensitive. Ask for permission only when needed, share only with explicit consent, and stop tracking when the group session ends. A trained guide and established group headcounts remain essential.
