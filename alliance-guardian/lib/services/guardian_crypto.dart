import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// One-session AES-256-GCM protection for Guardian heartbeat frames.
///
/// The pairing bundle is a 256-bit random key plus a 32-bit nonce prefix.
/// Share the bundle out-of-band with the intended partner; never send it over
/// the public BLE discovery service.
class GuardianCryptoSession {
  GuardianCryptoSession._(this._key, this._noncePrefix);

  static const int protocolVersion = 1;
  static const int heartbeatMarker = 0xA1;
  static const int _keyLength = 32;
  static const int _prefixLength = 4;
  static const int _headerLength = 1 + 8;
  static const int _tagLength = 16;

  static final AesGcm _cipher = AesGcm.with256bits();

  final SecretKey _key;
  final List<int> _noncePrefix;
  int _sendSequence = 0;
  int _lastReceivedSequence = 0;

  /// Generates a high-entropy one-time pairing bundle for manual/QR transfer.
  static Future<String> createPairingBundle() async {
    final key = await _cipher.newSecretKey();
    final keyBytes = await key.extractBytes();
    final random = Random.secure();
    final prefix = List<int>.generate(_prefixLength, (_) => random.nextInt(256));
    return base64UrlEncode(<int>[...keyBytes, ...prefix]).replaceAll('=', '');
  }

  factory GuardianCryptoSession.fromPairingBundle(String bundle) {
    final normalized = bundle.trim().replaceAll(RegExp(r'\s+'), '');
    final decoded = base64Url.decode(base64Url.normalize(normalized));
    if (decoded.length != _keyLength + _prefixLength) {
      throw const FormatException('رمز الربط غير صالح. أعد نسخه كاملاً من هاتف المرشد.');
    }
    return GuardianCryptoSession._(
      SecretKey(decoded.sublist(0, _keyLength)),
      decoded.sublist(_keyLength),
    );
  }

  Future<Uint8List> encryptHeartbeat() async {
    if (_sendSequence >= 0x7fffffffffffffff) {
      throw StateError('انتهى عداد الجلسة؛ أنشئ رمز ربط جديداً.');
    }
    final sequence = ++_sendSequence;
    final sequenceBytes = _sequenceBytes(sequence);
    final nonce = <int>[..._noncePrefix, ...sequenceBytes];
    final aad = <int>[protocolVersion, ..._noncePrefix, ...sequenceBytes];
    final box = await _cipher.encrypt(
      <int>[heartbeatMarker],
      secretKey: _key,
      nonce: nonce,
      aad: aad,
    );
    return Uint8List.fromList(<int>[
      protocolVersion,
      ...sequenceBytes,
      ...box.cipherText,
      ...box.mac.bytes,
    ]);
  }

  Future<bool> verifyHeartbeat(List<int> frame) async {
    // version + sequence + one encrypted byte + 128-bit GCM tag
    if (frame.length != _headerLength + 1 + _tagLength ||
        frame[0] != protocolVersion) {
      return false;
    }
    final sequenceBytes = frame.sublist(1, 9);
    final sequenceData = ByteData.sublistView(Uint8List.fromList(sequenceBytes));
    final sequence = sequenceData.getUint64(0, Endian.big);
    if (sequence == 0 || sequence <= _lastReceivedSequence) return false;

    final nonce = <int>[..._noncePrefix, ...sequenceBytes];
    final aad = <int>[protocolVersion, ..._noncePrefix, ...sequenceBytes];
    try {
      final clear = await _cipher.decrypt(
        SecretBox(
          frame.sublist(9, 10),
          nonce: nonce,
          mac: Mac(frame.sublist(10)),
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
