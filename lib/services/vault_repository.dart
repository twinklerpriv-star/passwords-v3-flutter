import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/vault_data.dart';
import 'vault_crypto_service.dart';

typedef DirectoryProvider = Future<Directory> Function();

abstract interface class IVaultRepository {
  Future<bool> vaultExists();
  Future<VaultSessionKey> createNewVault(String masterPassword);
  Future<({VaultData data, VaultSessionKey sessionKey})> unlockAndLoad(
    String masterPassword,
  );
  Future<void> saveVaultData(
    VaultData data,
    VaultSessionKey sessionKey,
  );
  Future<VaultSessionKey> changeMasterPassword(
    VaultData data,
    VaultSessionKey oldSessionKey,
    String newMasterPassword,
  );
  Future<String> exportEncryptedBackup();
  Future<({VaultData data, VaultSessionKey sessionKey})> importEncryptedBackup(
    String encryptedJson,
    String backupMasterPassword,
  );
}

class FileVaultRepository implements IVaultRepository {
  static const String vaultFileName = 'vault.enc.json';
  static const String tempFileName = 'vault.enc.tmp';

  final VaultCryptoService _crypto;
  final DirectoryProvider _directoryProvider;

  FileVaultRepository({
    VaultCryptoService? crypto,
    DirectoryProvider? directoryProvider,
  })  : _crypto = crypto ?? VaultCryptoService(),
        _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  Future<File> _vaultFile() async {
    final dir = await _directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$vaultFileName');
  }

  Future<File> _tempFile() async {
    final dir = await _directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$tempFileName');
  }

  @override
  Future<bool> vaultExists() async {
    final file = await _vaultFile();
    return file.exists();
  }

  Future<void> _atomicWriteRaw(String content) async {
    final tmp = await _tempFile();
    final target = await _vaultFile();
    await tmp.writeAsString(content, flush: true);
    if (await target.exists()) {
      await target.delete();
    }
    await tmp.rename(target.path);
  }

  @override
  Future<VaultSessionKey> createNewVault(String masterPassword) async {
    final result = await _crypto.encryptWithNewSalt(
      const VaultData().encode(),
      masterPassword,
    );
    await _atomicWriteRaw(jsonEncode(result.payload.toJson()));
    return result.sessionKey;
  }

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> unlockAndLoad(
    String masterPassword,
  ) async {
    final file = await _vaultFile();
    if (!await file.exists()) {
      throw const FileSystemException('Tresor-Datei existiert nicht.');
    }
    final raw = await file.readAsString();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Ungültige Tresor-Struktur.');
    }
    final payload = EncryptedVaultPayload.fromJson(decoded);
    final decrypted = await _crypto.decryptAndOpenSession(payload, masterPassword);
    return (
      data: VaultData.decode(decrypted.plainJson),
      sessionKey: decrypted.sessionKey,
    );
  }

  @override
  Future<void> saveVaultData(
    VaultData data,
    VaultSessionKey sessionKey,
  ) async {
    final payload = await _crypto.encryptWithSessionKey(data.encode(), sessionKey);
    await _atomicWriteRaw(jsonEncode(payload.toJson()));
  }

  @override
  Future<VaultSessionKey> changeMasterPassword(
    VaultData data,
    VaultSessionKey oldSessionKey,
    String newMasterPassword,
  ) async {
    final result = await _crypto.encryptWithNewSalt(
      data.encode(),
      newMasterPassword,
    );
    await _atomicWriteRaw(jsonEncode(result.payload.toJson()));
    oldSessionKey.wipe();
    return result.sessionKey;
  }

  @override
  Future<String> exportEncryptedBackup() async {
    final file = await _vaultFile();
    if (!await file.exists()) {
      throw const FileSystemException('Kein Tresor für Export vorhanden.');
    }
    return file.readAsString();
  }

  @override
  Future<({VaultData data, VaultSessionKey sessionKey})> importEncryptedBackup(
    String encryptedJson,
    String backupMasterPassword,
  ) async {
    final decoded = jsonDecode(encryptedJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Ungültiges Backup-JSON-Format.');
    }
    final payload = EncryptedVaultPayload.fromJson(decoded);
    final decrypted = await _crypto.decryptAndOpenSession(
      payload,
      backupMasterPassword,
    );
    final vaultData = VaultData.decode(decrypted.plainJson);
    await _atomicWriteRaw(jsonEncode(payload.toJson()));
    return (data: vaultData, sessionKey: decrypted.sessionKey);
  }
}
