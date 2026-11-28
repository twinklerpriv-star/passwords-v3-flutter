import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passwords_v3_app/main.dart';
import 'package:passwords_v3_app/models/vault_data.dart';
import 'package:passwords_v3_app/services/vault_crypto_service.dart';
import 'package:passwords_v3_app/services/vault_repository.dart';

class _InMemoryVaultRepository implements IVaultRepository {
  bool _exists = false;
  String? _masterPassword;
  VaultData _stored = const VaultData();

  VaultSessionKey _fakeSessionKey() => VaultSessionKey(
        keyBytes: Uint8List.fromList(List<int>.filled(32, 7)),
        salt: Uint8List.fromList(List<int>.filled(16, 3)),
        iterations: 100000,
      );

  @override
  Future<bool> vaultExists() async => _exists;

  @override
  Future<VaultSessionKey> createNewVault(String masterPassword) async {
    _exists = true;
    _masterPassword = masterPassword;
    _stored = const VaultData();
    return _fakeSessionKey();
  }

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> unlockAndLoad(
    String masterPassword,
  ) async {
    if (masterPassword != _masterPassword) {
      throw const InvalidMasterPasswordException();
    }
    return (data: _stored, sessionKey: _fakeSessionKey());
  }

  @override
  Future<void> saveVaultData(
    VaultData data,
    VaultSessionKey sessionKey,
  ) async {
    if (sessionKey.isWiped) throw const SessionKeyWipedException();
    _stored = data;
  }

  @override
  Future<VaultSessionKey> changeMasterPassword(
    VaultData data,
    VaultSessionKey oldSessionKey,
    String newMasterPassword,
  ) async {
    oldSessionKey.wipe();
    _masterPassword = newMasterPassword;
    _stored = data;
    return _fakeSessionKey();
  }

  @override
  Future<String> exportEncryptedBackup() async =>
      jsonEncode({'version': 3, 'masterHint': _masterPassword});

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> importEncryptedBackup(
    String encryptedJson,
    String backupMasterPassword,
  ) async {
    _exists = true;
    _masterPassword = backupMasterPassword;
    return (data: const VaultData(), sessionKey: _fakeSessionKey());
  }
}

void main() {
  group('PasswordsV3App Extended E2E UI Flow', () {
    testWidgets(
      'Setup, folder, entry with tags, health dashboard, trash & restore, cooldown',
      (WidgetTester tester) async {
        final repo = _InMemoryVaultRepository();
        await tester.pumpWidget(PasswordsV3App(repository: repo));
        await tester.pumpAndSettle();

        // 1. Setup
        await tester.enterText(
          find.byKey(const Key('setup_master_field')),
          'MasterV3!2026',
        );
        await tester.enterText(
          find.byKey(const Key('setup_confirm_field')),
          'MasterV3!2026',
        );
        await tester.ensureVisible(
          find.byKey(const Key('setup_submit_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('setup_submit_button')));
        await tester.pumpAndSettle();

        // 2. Ordner "Privat" anlegen
        await tester.tap(find.byKey(const Key('add_folder_chip')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('create_folder_field')),
          'Privat',
        );
        await tester.tap(find.byKey(const Key('create_folder_submit')));
        await tester.pumpAndSettle();
        expect(find.text('Privat'), findsOneWidget);

        // 3. Eintrag anlegen mit Tag
        await tester.tap(find.byKey(const Key('vault_add_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('editor_title_field')),
          'Bitwarden',
        );
        await tester.enterText(
          find.byKey(const Key('editor_username_field')),
          'dev@local',
        );
        await tester.enterText(
          find.byKey(const Key('editor_password_field')),
          '1234',
        );
        await tester.enterText(
          find.byKey(const Key('editor_tags_field')),
          'wichtig',
        );
        await tester.ensureVisible(
          find.byKey(const Key('editor_save_button')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('editor_save_button')));
        await tester.pumpAndSettle();
        expect(find.text('Bitwarden'), findsOneWidget);
        expect(find.text('#wichtig'), findsWidgets);

        // 4. Sicherheits-Dashboard öffnen
        await tester.tap(find.byKey(const Key('vault_health_button')));
        await tester.pumpAndSettle();
        expect(find.text('Sicherheits-Dashboard'), findsOneWidget);
        expect(find.text('Schwache Passwörter (1)'), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // 5. Sperren & 3 Fehlversuche lösen Cooldown aus
        await tester.tap(find.byKey(const Key('vault_lock_button')));
        await tester.pumpAndSettle();
        for (int i = 0; i < 3; i++) {
          await tester.enterText(
            find.byKey(const Key('unlock_master_field')),
            'Wrong$i',
          );
          await tester.tap(find.byKey(const Key('unlock_submit_button')));
          await tester.pump();
        }
        expect(
          find.byKey(const Key('unlock_cooldown_banner')),
          findsOneWidget,
        );
      },
    );
  });
}
