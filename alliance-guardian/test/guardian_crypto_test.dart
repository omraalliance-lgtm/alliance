import 'package:flutter_test/flutter_test.dart';
import 'package:alliance_guardian/services/guardian_crypto.dart';

void main() {
  group('GuardianCryptoSession', () {
    test('encrypts and authenticates a heartbeat across matching sessions', () async {
      final bundle = await GuardianCryptoSession.createPairingBundle();
      final sender = GuardianCryptoSession.fromPairingBundle(bundle);
      final receiver = GuardianCryptoSession.fromPairingBundle(bundle);

      final frame = await sender.encryptHeartbeat();

      expect(await receiver.verifyHeartbeat(frame), isTrue);
    });

    test('rejects replayed heartbeat frames', () async {
      final bundle = await GuardianCryptoSession.createPairingBundle();
      final sender = GuardianCryptoSession.fromPairingBundle(bundle);
      final receiver = GuardianCryptoSession.fromPairingBundle(bundle);
      final frame = await sender.encryptHeartbeat();

      expect(await receiver.verifyHeartbeat(frame), isTrue);
      expect(await receiver.verifyHeartbeat(frame), isFalse);
    });

    test('rejects tampered frames', () async {
      final bundle = await GuardianCryptoSession.createPairingBundle();
      final sender = GuardianCryptoSession.fromPairingBundle(bundle);
      final receiver = GuardianCryptoSession.fromPairingBundle(bundle);
      final frame = await sender.encryptHeartbeat();
      frame[21] ^= 0x01;

      expect(await receiver.verifyHeartbeat(frame), isFalse);
    });

    test('rejects a heartbeat encrypted with a different pairing key', () async {
      final senderBundle = await GuardianCryptoSession.createPairingBundle();
      final otherBundle = await GuardianCryptoSession.createPairingBundle();
      final sender = GuardianCryptoSession.fromPairingBundle(senderBundle);
      final receiver = GuardianCryptoSession.fromPairingBundle(otherBundle);
      final frame = await sender.encryptHeartbeat();

      expect(await receiver.verifyHeartbeat(frame), isFalse);
    });

    test('rejects malformed pairing bundles', () {
      expect(
        () => GuardianCryptoSession.fromPairingBundle('short-code'),
        throwsFormatException,
      );
    });
  });
}
