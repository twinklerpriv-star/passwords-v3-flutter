import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:passwords_v3_app/controllers/vault_controller.dart';
import 'package:passwords_v3_app/models/vault_data.dart';
import 'package:passwords_v3_app/models/vault_entry.dart';
import 'package:passwords_v3_app/services/vault_crypto_service.dart';
import 'package:passwords_v3_app/services/vault_repository.dart';

class _MockVaultRepository implements IVaultRepository {
  bool shouldFailOnSave = false;
  VaultSessionKey? lastCreatedKey;
  VaultData stored = const VaultData();

  VaultSessionKey _key() {
    final k = VaultSessionKey(
      keyBytes: Uint8List.fromList(List<int>.filled(32, 9)),
      salt: Uint8List.fromList(List<int>.filled(16, 4)),
      iterations: 100000,
    );
    lastCreatedKey = k;
    return k;
  }

  @override
  Future<bool> vaultExists() async => false;

  @override
  Future<VaultSessionKey> createNewVault(String masterPassword) async {
    stored = const VaultData();
    return _key();
  }

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> unlockAndLoad(
    String masterPassword,
  ) async =>
      (data: stored, sessionKey: _key());

  @override
  Future<void> saveVaultData(
    VaultData data,
    VaultSessionKey sessionKey,
  ) async {
    if (shouldFailOnSave) throw const FileSystemException('Disk full');
    stored = data;
  }

  @override
  Future<VaultSessionKey> changeMasterPassword(
    VaultData data,
    VaultSessionKey oldSessionKey,
    String newMasterPassword,
  ) async {
    oldSessionKey.wipe();
    stored = data;
    return _key();
  }

  @override
  Future<String> exportEncryptedBackup() async => '{"version":3}';

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> importEncryptedBackup(
    String encryptedJson,
    String backupMasterPassword,
  ) async =>
      (data: stored, sessionKey: _key());
}

void main() {
  group('VaultController (Folders, Trash, History, Health, Error-Rollback)', () {
    test('I/O failure on saveEntry rolls back state and returns error', () async {
      final repo = _MockVaultRepository();
      final controller = VaultController(repository: repo);
      await controller.initialize();
      await controller.createVault('Master!2026');

      repo.shouldFailOnSave = true;
      final now = DateTime.now().toUtc();
      final err = await controller.saveEntry(
        VaultEntry(
          id: '1',
          title: 'Test',
          username: 'u',
          password: 'p',
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(err, isNotNull);
      expect(controller.entries, isEmpty);
      controller.lock();
      expect(repo.lastCreatedKey!.isWiped, isTrue);
      controller.dispose();
    });

    test('Folders hierarchy, soft-delete/restore, password history & health report', () async {
      final repo = _MockVaultRepository();
      final controller = VaultController(repository: repo);
      await controller.createVault('Master!2026');

      // 1. Ordner & Unterordner anlegen
      await controller.createFolder('Privat');
      final rootFolder = controller.folders.first;
      await controller.createFolder('Finanzen', parentId: rootFolder.id);
      final subFolder = controller.folders.last;

      final breadcrumb = controller.folderPath(subFolder.id);
      expect(breadcrumb.map((f) => f.name).toList(), ['Privat', 'Finanzen']);

      // 2. Eintrag mit altem Datum + schwachem Passwort anlegen & ändern -> History
      final oldDate = DateTime.now().toUtc().subtract(const Duration(days: 200));
      final e1 = VaultEntry(
        id: 'e1',
        title: 'Bank',
        username: 'user1',
        password: 'weak123',
        folderId: subFolder.id,
        tags: const ['bank'],
        createdAt: oldDate,
        updatedAt: oldDate,
      );
      final e2 = VaultEntry(
        id: 'e2',
        title: 'Shop',
        username: 'user2',
        password: 'weak123', // absichtlich wiederverwendet
        createdAt: oldDate,
        updatedAt: oldDate,
      );
      await controller.saveEntry(e1);
      await controller.saveEntry(e2);

      // Health Report prüfen
      final health = controller.computeHealthReport();
      expect(health.weakEntries.length, 2);
      expect(health.reusedEntries.length, 2);
      expect(health.oldEntries.length, 2);
      expect(health.healthScore, 0);

      // Passwort ändern -> History wird automatisch gespeichert
      await controller.saveEntry(
        e1.copyWith(password: 'SuperStr0ng!2026#', updatedAt: DateTime.now().toUtc()),
      );
      final updatedE1 = controller.entries.firstWhere((e) => e.id == 'e1');
      expect(updatedE1.passwordHistory.length, 1);
      expect(updatedE1.passwordHistory.first.password, 'weak123');

      // Soft-Delete & Restore
      await controller.softDeleteEntry('e2');
      expect(controller.activeEntries.length, 1);
      expect(controller.trashEntries.length, 1);

      await controller.restoreEntry('e2');
      expect(controller.activeEntries.length, 2);
      expect(controller.trashEntries, isEmpty);

      // Ordner löschen -> Einträge wandern nach oben (kein Datenverlust)
      await controller.deleteFolder(subFolder.id);
      final movedE1 = controller.entries.firstWhere((e) => e.id == 'e1');
      expect(movedE1.folderId, rootFolder.id);

      controller.dispose();
    });
  });
}
