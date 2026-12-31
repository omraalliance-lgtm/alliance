# Alliance Guardian Web — Prototype

Arabic-first installable PWA companion for Alliance Travel.

## Included in this first web milestone
- Pilgrim and Guide entry screens.
- GPS location capture with accuracy and timestamp.
- Local persistence of the last known location.
- Offline app-shell cache after the first successful load.
- SOS/share actions that package coordinates into a map link; SMS requires cellular SMS service.
- 30 m target displayed as a product setting, not a claimed measured distance.

## Important limitations
This static GitHub Pages PWA does not yet synchronize locations between separate phones. A locally generated group code is only a placeholder until a secure backend is connected. It does not send automatic separation alerts between users. Two phones cannot compare their GPS positions offline without a communication channel.

For online live groups and 30 m geofence alerts, configure a realtime backend (for example Firebase or Supabase), authentication/role binding, location expiry, and push notification delivery. This requires creating and configuring a backend project and its public client settings. Offline mode can cache the app and last location, but cannot deliver remote live alerts. SMS SOS can work without mobile data only when cellular voice/SMS service is available and the user sends the message.

## Deployment
The web companion is placed under guardian-web/ to avoid changing the existing Umrah site at the repository root. If GitHub Pages serves the repository root, the intended URL is:
https://omraalliance-lgtm.github.io/alliance/guardian-web/

## Security and safety
Do not use this prototype as the only pilgrim-safety mechanism. Do not enter sensitive personal details. Real-time location sharing must be opt-in, limited to an active group, protected by authentication, and automatically expire when the session ends.