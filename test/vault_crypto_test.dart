import 'package:flutter_test/flutter_test.dart';
import 'package:passwords_v3_app/services/password_generator.dart';
import 'package:passwords_v3_app/services/vault_crypto_service.dart';

void main() {
  group('VaultCryptoService v3 (Isolate, SessionKey, Wiping)', () {
    final crypto = VaultCryptoService(useIsolate: true);

    test('encryptWithNewSalt & decryptAndOpenSession roundtrip via Isolate', () async {
      const secretData = '[{"title":"Bitwarden","password":"v3!Secret"}]';
      const master = 'MasterV3!2026';

      final created = await crypto.encryptWithNewSalt(secretData, master);
      try {
        expect(created.payload.iterations, VaultCryptoService.defaultIterations);
        expect(created.payload.cipherBase64.contains('Bitwarden'), isFalse);

        final opened = await crypto.decryptAndOpenSession(created.payload, master);
        try {
          expect(opened.plainJson, secretData);
          expect(opened.sessionKey.isWiped, isFalse);
        } finally {
          opened.sessionKey.wipe();
        }
      } finally {
        created.sessionKey.wipe();
      }
    });

    test('Session key reuse generates fresh nonce per encryption', () async {
      final created = await crypto.encryptWithNewSalt('initial', 'Master!123');
      final session = created.sessionKey;
      try {
        final p1 = await crypto.encryptWithSessionKey('data-one', session);
        final p2 = await crypto.encryptWithSessionKey('data-one', session);

        expect(p1.saltBase64, p2.saltBase64);
        expect(p1.nonceBase64, isNot(p2.nonceBase64));
        expect(p1.cipherBase64, isNot(p2.cipherBase64));
      } finally {
        session.wipe();
      }
    });

    test('Session key wipe zeros out memory and throws on reuse', () async {
      final created = await crypto.encryptWithNewSalt('test', 'Master!123');
      final session = created.sessionKey;
      expect(session.keyBytesView.any((b) => b != 0), isTrue);

      session.wipe();
      expect(session.isWiped, isTrue);
      expect(
        () => session.toSecretKey(),
        throwsA(isA<SessionKeyWipedException>()),
      );
    });

    test('Wrong master password throws InvalidMasterPasswordException', () async {
      final created = await crypto.encryptWithNewSalt('{"ok":true}', 'Right!99');
      created.sessionKey.wipe();

      expect(
        () => crypto.decryptAndOpenSession(created.payload, 'Wrong!99'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );
    });
  });

  group('PasswordGenerator', () {
    test('Clamps length to [8, 64] and includes requested sets', () {
      final gen = PasswordGenerator();
      expect(gen.generate(length: 2).length, 8);
      expect(gen.generate(length: 99).length, 64);
      final strong = gen.generate(length: 20);
      expect(strong.length, 20);
      expect(RegExp(r'[A-Z]').hasMatch(strong), isTrue);
      expect(RegExp(r'[0-9]').hasMatch(strong), isTrue);
    });
  });
}
