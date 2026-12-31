import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// One-session AES-256-GCM protection for Guardian heartbeat frames.
///
/// The pairing bundle is a fresh 256-bit random key. Share it out-of-band
/// with the intended partner; it is never sent over the public BLE service.
class GuardianCryptoSession {
  GuardianCryptoSession._(this._key);

  static const int protocolVersion = 1;
  static const int heartbeatMarker = 0xA1;
  static const int heartbeatFrameLength = 38;
  static const int _keyLength = 32;
  static const int _headerLength = 1 + 8;
  static const int _nonceLength = 12;
  static const int _tagLength = 16;

  static final AesGcm _cipher = AesGcm.with256bits();

  final SecretKey _key;
  int _sendSequence = 0;
  int _lastReceivedSequence = 0;
  Future<void> _verificationTail = Future<void>.value();

  /// Generates a high-entropy one-time pairing bundle for manual/QR transfer.
  static Future<String> createPairingBundle() async {
    final key = await _cipher.newSecretKey();
    final keyBytes = await key.extractBytes();
    return base64UrlEncode(keyBytes).replaceAll('=', '');
  }

  factory GuardianCryptoSession.fromPairingBundle(String bundle) {
    final normalized = bundle.trim().replaceAll(RegExp(r'\s+'), '');
    final decoded = base64Url.decode(base64Url.normalize(normalized));
    if (decoded.length != _keyLength) {
      throw const FormatException('رمز الربط غير صالح. أعد نسخه كاملاً من هاتف المرشد.');
    }
    return GuardianCryptoSession._(SecretKey(decoded));
  }

  Future<Uint8List> encryptHeartbeat() async {
    if (_sendSequence >= 0x7fffffffffffffff) {
      throw StateError('انتهى عداد الجلسة؛ أنشئ رمز ربط جديداً.');
    }
    final sequence = ++_sendSequence;
    final sequenceBytes = _sequenceBytes(sequence);
    final aad = <int>[protocolVersion, ...sequenceBytes];
    // The cryptography package supplies a fresh secure 96-bit nonce.
    final box = await _cipher.encrypt(
      <int>[heartbeatMarker],
      secretKey: _key,
      aad: aad,
    );
    return Uint8List.fromList(<int>[
      protocolVersion,
      ...sequenceBytes,
      ...box.nonce,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  Future<bool> verifyHeartbeat(List<int> frame) {
    // Serialize verification so concurrent BLE write callbacks cannot race
    // the replay counter while AES-GCM decryption is awaiting completion.
    final completer = Completer<bool>();
    _verificationTail = _verificationTail.then((_) async {
      var accepted = false;
      try {
        accepted = await _verifyHeartbeat(frame);
      } catch (_) {
        accepted = false;
      }
      if (!completer.isCompleted) completer.complete(accepted);
    });
    return completer.future;
  }

  Future<bool> _verifyHeartbeat(List<int> frame) async {
    // version + sequence + 96-bit nonce + encrypted byte + 128-bit GCM tag
    if (frame.length != _headerLength + _nonceLength + 1 + _tagLength ||
        frame[0] != protocolVersion) {
      return false;
    }
    final sequenceBytes = frame.sublist(1, 9);
    final sequenceData = ByteData.sublistView(Uint8List.fromList(sequenceBytes));
    final sequence = sequenceData.getUint64(0, Endian.big);
    if (sequence == 0 || sequence <= _lastReceivedSequence) return false;

    final aad = <int>[protocolVersion, ...sequenceBytes];
    try {
      final clear = await _cipher.decrypt(
        SecretBox(
          frame.sublist(21, 22),
          nonce: frame.sublist(9, 21),
          mac: Mac(frame.sublist(22)),
        ),
        secretKey: _key,
        aad: aad,
      );
      if (clear.length != 1 || clear.first != heartbeatMarker) return false;
      _lastReceivedSequence = sequence;
      return true;
    } on SecretBoxAuthenticationError {
      return false;
    } on FormatException {
      return false;
    }
  }

  static List<int> _sequenceBytes(int sequence) {
    final data = ByteData(8)..setUint64(0, sequence, Endian.big);
    return data.buffer.asUint8List();
  }
}
