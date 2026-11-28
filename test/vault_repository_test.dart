import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:passwords_v3_app/models/vault_data.dart';
import 'package:passwords_v3_app/models/vault_entry.dart';
import 'package:passwords_v3_app/models/vault_folder.dart';
import 'package:passwords_v3_app/services/vault_crypto_service.dart';
import 'package:passwords_v3_app/services/vault_repository.dart';

void main() {
  group('FileVaultRepository v3 (Folders, Entries, Re-Encryption, Backup)', () {
    late Directory tempDir;
    late FileVaultRepository repo;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('passwords_v3_repo_test_');
      repo = FileVaultRepository(directoryProvider: () async => tempDir);
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('create, save folders & entries, changeMasterPassword & wipe old key', () async {
      final key1 = await repo.createNewVault('OldMaster!1');
      final now = DateTime.now().toUtc();
      const folder = VaultFolder(id: 'f1', name: 'Finanzen');
      final entry = VaultEntry(
        id: 'e1',
        type: VaultEntryType.card,
        title: 'Bankkarte',
        username: 'DE893704',
        password: 'CloudSecret!42',
        folderId: 'f1',
        isFavorite: true,
        tags: const ['bank', 'wichtig'],
        customFields: const {'PIN': '9911'},
        createdAt: now,
        updatedAt: now,
      );

      final data = VaultData(folders: const [folder], entries: [entry]);
      await repo.saveVaultData(data, key1);

      final rawDisk = await repo.exportEncryptedBackup();
      expect(rawDisk.contains('Bankkarte'), isFalse);
      expect(rawDisk.contains('CloudSecret!42'), isFalse);

      final key2 = await repo.changeMasterPassword(data, key1, 'NewMaster!2');
      expect(key1.isWiped, isTrue);
      key2.wipe();

      expect(
        () => repo.unlockAndLoad('OldMaster!1'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );

      final reloaded = await repo.unlockAndLoad('NewMaster!2');
      expect(reloaded.data.folders.length, 1);
      expect(reloaded.data.folders.first.name, 'Finanzen');
      expect(reloaded.data.entries.first.customFields['PIN'], '9911');
      expect(reloaded.data.entries.first.isFavorite, isTrue);
      reloaded.sessionKey.wipe();
    });

    test('export & import backup validates password before overwriting', () async {
      final key = await repo.createNewVault('BackupPass!1');
      final now = DateTime.now().toUtc();
      await repo.saveVaultData(
        VaultData(
          entries: [
            VaultEntry(
              id: 'b1',
              title: 'GitLab',
              username: 'dev@org',
              password: 'GitSecret!99',
              createdAt: now,
              updatedAt: now,
            ),
          ],
        ),
        key,
      );
      key.wipe();

      final backupJson = await repo.exportEncryptedBackup();

      expect(
        () => repo.importEncryptedBackup(backupJson, 'WrongBackupPass'),
        throwsA(isA<InvalidMasterPasswordException>()),
      );

      final dir2 = await Directory.systemTemp.createTemp('passwords_v3_import_');
      try {
        final repo2 = FileVaultRepository(directoryProvider: () async => dir2);
        final imported = await repo2.importEncryptedBackup(backupJson, 'BackupPass!1');
        expect(imported.data.entries.length, 1);
        expect(imported.data.entries.first.title, 'GitLab');
        imported.sessionKey.wipe();
      } finally {
        await dir2.delete(recursive: true);
      }
    });
  });
}
