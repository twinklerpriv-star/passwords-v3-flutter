import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';

class InvalidMasterPasswordException implements Exception {
  final String message;
  const InvalidMasterPasswordException([
    this.message = 'Das Master-Passwort ist falsch oder der Tresor ist beschädigt.',
  ]);

  @override
  String toString() => message;
}

class SessionKeyWipedException implements Exception {
  const SessionKeyWipedException();

  @override
  String toString() => 'Sitzungsschlüssel wurde bereits aus dem Speicher gelöscht.';
}

/// Hält den abgeleiteten 32-Byte AES-Schlüssel als veränderbare Bytes im RAM
/// und unterstützt aktives Überschreiben mit Nullen beim Sperren.
class VaultSessionKey {
  final Uint8List _keyBytes;
  final Uint8List salt;
  final int iterations;
  bool _isWiped = false;

  VaultSessionKey({
    required Uint8List keyBytes,
    required Uint8List salt,
    required this.iterations,
  })  : _keyBytes = Uint8List.fromList(keyBytes),
        salt = Uint8List.fromList(salt);

  bool get isWiped => _isWiped;

  Uint8List get keyBytesView {
    if (_isWiped) {
      throw const SessionKeyWipedException();
    }
    return Uint8List.fromList(_keyBytes);
  }

  SecretKey toSecretKey() {
    if (_isWiped) {
      throw const SessionKeyWipedException();
    }
    return SecretKey(_keyBytes);
  }

  /// Überschreibt sämtliche Schlüsselbytes aktiv im Arbeitsspeicher mit Nullen.
  void wipe() {
    if (_isWiped) return;
    _keyBytes.fillRange(0, _keyBytes.length, 0);
    salt.fillRange(0, salt.length, 0);
    _isWiped = true;
  }
}

class EncryptedVaultPayload {
  final int version;
  final int iterations;
  final String saltBase64;
  final String nonceBase64;
  final String cipherBase64;
  final String macBase64;

  const EncryptedVaultPayload({
    this.version = 3,
    required this.iterations,
    required this.saltBase64,
    required this.nonceBase64,
    required this.cipherBase64,
    required this.macBase64,
  });

  Map<String, dynamic> toJson() => {
        'version': version,
        'iterations': iterations,
        'salt': saltBase64,
        'nonce': nonceBase64,
        'cipher': cipherBase64,
        'mac': macBase64,
      };

  factory EncryptedVaultPayload.fromJson(Map<String, dynamic> json) {
    if (json['iterations'] is! int ||
        json['salt'] is! String ||
        json['nonce'] is! String ||
        json['cipher'] is! String ||
        json['mac'] is! String) {
      throw const FormatException('Ungültiges Tresor- oder Backup-Format.');
    }
    return EncryptedVaultPayload(
      version: (json['version'] as int?) ?? 3,
      iterations: json['iterations'] as int,
      saltBase64: json['salt'] as String,
      nonceBase64: json['nonce'] as String,
      cipherBase64: json['cipher'] as String,
      macBase64: json['mac'] as String,
    );
  }
}

Future<Uint8List> _derivePbkdf2BytesIsolate(
  String masterPassword,
  Uint8List salt,
  int iterations,
) async {
  final pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: iterations,
    bits: 256,
  );
  final secretKey = await pbkdf2.deriveKeyFromPassword(
    password: masterPassword,
    nonce: salt,
  );
  final raw = await secretKey.extractBytes();
  return Uint8List.fromList(raw);
}

class VaultCryptoService {
  static const int defaultIterations = 100000;
  static const int minIterations = 100000;
  static const int maxIterations = 600000;
  static const int saltLength = 16;
  static const int nonceLength = 12;

  final AesGcm _aesGcm = AesGcm.with256bits();
  final Random _secureRandom = Random.secure();
  final bool useIsolate;

  VaultCryptoService({this.useIsolate = true});

  Uint8List _randomBytes(int length) => Uint8List.fromList(
        List<int>.generate(length, (_) => _secureRandom.nextInt(256)),
      );

  Future<VaultSessionKey> deriveSessionKey(
    String masterPassword,
    Uint8List salt, {
    int iterations = defaultIterations,
  }) async {
    if (masterPassword.isEmpty) {
      throw ArgumentError('Master-Passwort darf nicht leer sein.');
    }
    final clampedIterations = iterations.clamp(minIterations, maxIterations);
    final saltCopy = Uint8List.fromList(salt);

    final keyBytes = useIsolate
        ? await Isolate.run(
            () => _derivePbkdf2BytesIsolate(
              masterPassword,
              saltCopy,
              clampedIterations,
            ),
          )
        : await _derivePbkdf2BytesIsolate(
            masterPassword,
            saltCopy,
            clampedIterations,
          );

    final session = VaultSessionKey(
      keyBytes: keyBytes,
      salt: saltCopy,
      iterations: clampedIterations,
    );
    keyBytes.fillRange(0, keyBytes.length, 0);
    return session;
  }

  Future<({EncryptedVaultPayload payload, VaultSessionKey sessionKey})>
      encryptWithNewSalt(
    String plainJson,
    String masterPassword, {
    int iterations = defaultIterations,
  }) async {
    final salt = _randomBytes(saltLength);
    final sessionKey = await deriveSessionKey(
      masterPassword,
      salt,
      iterations: iterations,
    );
    final payload = await encryptWithSessionKey(plainJson, sessionKey);
    return (payload: payload, sessionKey: sessionKey);
  }

  Future<EncryptedVaultPayload> encryptWithSessionKey(
    String plainJson,
    VaultSessionKey sessionKey,
  ) async {
    final nonce = _randomBytes(nonceLength);
    final secretBox = await _aesGcm.encrypt(
      utf8.encode(plainJson),
      secretKey: sessionKey.toSecretKey(),
      nonce: nonce,
    );

    return EncryptedVaultPayload(
      iterations: sessionKey.iterations,
      saltBase64: base64Encode(sessionKey.salt),
      nonceBase64: base64Encode(secretBox.nonce),
      cipherBase64: base64Encode(secretBox.cipherText),
      macBase64: base64Encode(secretBox.mac.bytes),
    );
  }

  Future<({String plainJson, VaultSessionKey sessionKey})> decryptAndOpenSession(
    EncryptedVaultPayload payload,
    String masterPassword,
  ) async {
    if (masterPassword.isEmpty) {
      throw const InvalidMasterPasswordException();
    }
    final salt = Uint8List.fromList(base64Decode(payload.saltBase64));
    final nonce = base64Decode(payload.nonceBase64);
    final cipherText = base64Decode(payload.cipherBase64);
    final macBytes = base64Decode(payload.macBase64);

    final sessionKey = await deriveSessionKey(
      masterPassword,
      salt,
      iterations: payload.iterations,
    );

    final secretBox = SecretBox(
      cipherText,
      nonce: nonce,
      mac: Mac(macBytes),
    );

    try {
      final clearBytes = await _aesGcm.decrypt(
        secretBox,
        secretKey: sessionKey.toSecretKey(),
      );
      return (plainJson: utf8.decode(clearBytes), sessionKey: sessionKey);
    } on SecretBoxAuthenticationError {
      sessionKey.wipe();
      throw const InvalidMasterPasswordException();
    }
  }

  static int evaluateStrength(String password) {
    if (password.length < 8) return 0;
    int score = 0;
    if (password.length >= 12) score++;
    if (RegExp(r'[A-Z]').hasMatch(password) &&
        RegExp(r'[a-z]').hasMatch(password)) {
      score++;
    }
    if (RegExp(r'[0-9]').hasMatch(password) &&
        RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
      score++;
    }
    return score.clamp(0, 3);
  }
}
