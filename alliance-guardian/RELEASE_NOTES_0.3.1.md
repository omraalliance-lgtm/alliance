# Alliance Guardian 0.3.1

- Android BLE permission compatibility: legacy fine-location permission is declared only through API 30.
- Android app display name: Alliance Guardian.
- iOS app display name: Alliance Guardian.
- Pilgrim receives sound and haptic feedback when the BLE heartbeat write fails.
- Heartbeat writes are serialized to preserve monotonic sequence ordering.
- QR pairing remains session-scoped and encrypted heartbeat frames use AES-256-GCM.

This is a development build. Real-device BLE, background behavior, and iOS signing/distribution remain acceptance requirements.
