import 'dart:collection';
import 'package:flutter/foundation.dart';
import '../models/vault_data.dart';
import '../models/vault_entry.dart';
import '../models/vault_folder.dart';
import '../services/password_health_service.dart';
import '../services/vault_crypto_service.dart';
import '../services/vault_repository.dart';

enum VaultAuthState { loading, needsSetup, locked, unlocked }

/// Zentraler State-Controller für Auth, Ordner-Hierarchie, Einträge,
/// Papierkorb, Passwort-Verlauf, Health-Analyse und RAM-Wiping.
class VaultController extends ChangeNotifier {
  static const int maxHistoryLength = 10;

  final IVaultRepository repository;
  final PasswordHealthService _healthService;

  VaultAuthState _authState = VaultAuthState.loading;
  VaultSessionKey? _sessionKey;
  List<VaultFolder> _folders = const [];
  List<VaultEntry> _entries = const [];
  String? _lastError;
  bool _isDisposed = false;

  VaultController({
    required this.repository,
    PasswordHealthService? healthService,
  }) : _healthService = healthService ?? PasswordHealthService();

  VaultAuthState get authState => _authState;
  UnmodifiableListView<VaultFolder> get folders => UnmodifiableListView(_folders);
  UnmodifiableListView<VaultEntry> get entries => UnmodifiableListView(_entries);
  String? get lastError => _lastError;

  List<VaultEntry> get activeEntries =>
      _entries.where((e) => !e.isDeleted).toList();

  List<VaultEntry> get trashEntries =>
      _entries.where((e) => e.isDeleted).toList();

  List<String> get allTags {
    final set = <String>{};
    for (final e in activeEntries) {
      for (final t in e.tags) {
        if (t.trim().isNotEmpty) set.add(t.trim());
      }
    }
    final list = set.toList()..sort();
    return list;
  }

  List<VaultFolder> childFolders(String? parentId) =>
      _folders.where((f) => f.parentId == parentId).toList();

  /// Liefert die Breadcrumb-Kette von der Wurzel bis zu [folderId] (Zyklus-sicher).
  List<VaultFolder> folderPath(String? folderId) {
    final path = <VaultFolder>[];
    final visited = <String>{};
    var currentId = folderId;
    while (currentId != null && !visited.contains(currentId)) {
      visited.add(currentId);
      final idx = _folders.indexWhere((f) => f.id == currentId);
      if (idx < 0) break;
      final folder = _folders[idx];
      path.insert(0, folder);
      currentId = folder.parentId;
    }
    return path;
  }

  PasswordHealthReport computeHealthReport({DateTime? now}) =>
      _healthService.analyze(_entries, now: now);

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  void clearError() {
    if (_lastError == null) return;
    _lastError = null;
    _safeNotify();
  }

  Future<void> initialize() async {
    try {
      final exists = await repository.vaultExists();
      _authState = exists ? VaultAuthState.locked : VaultAuthState.needsSetup;
      _lastError = null;
    } catch (_) {
      _authState = VaultAuthState.needsSetup;
      _lastError = 'Tresor-Status konnte nicht geprüft werden.';
    }
    _safeNotify();
  }

  Future<String?> createVault(String masterPassword) async {
    try {
      final sessionKey = await repository.createNewVault(masterPassword);
      if (_isDisposed) {
        sessionKey.wipe();
        return null;
      }
      _sessionKey?.wipe();
      _sessionKey = sessionKey;
      _folders = [];
      _entries = [];
      _authState = VaultAuthState.unlocked;
      _lastError = null;
      _safeNotify();
      return null;
    } catch (_) {
      const msg = 'Tresor konnte nicht erstellt werden.';
      _lastError = msg;
      _safeNotify();
      return msg;
    }
  }

  Future<String?> unlock(String masterPassword) async {
    try {
      final result = await repository.unlockAndLoad(masterPassword);
      if (_isDisposed) {
        result.sessionKey.wipe();
        return null;
      }
      _sessionKey?.wipe();
      _sessionKey = result.sessionKey;
      _folders = List<VaultFolder>.from(result.data.folders);
      _entries = List<VaultEntry>.from(result.data.entries);
      _authState = VaultAuthState.unlocked;
      _lastError = null;
      _safeNotify();
      return null;
    } on InvalidMasterPasswordException catch (e) {
      return e.message;
    } catch (_) {
      return 'Tresor konnte nicht entschlüsselt werden.';
    }
  }

  Future<String?> importBackup(
    String encryptedJson,
    String backupPassword,
  ) async {
    try {
      final result = await repository.importEncryptedBackup(
        encryptedJson,
        backupPassword,
      );
      if (_isDisposed) {
        result.sessionKey.wipe();
        return null;
      }
      _sessionKey?.wipe();
      _sessionKey = result.sessionKey;
      _folders = List<VaultFolder>.from(result.data.folders);
      _entries = List<VaultEntry>.from(result.data.entries);
      _authState = VaultAuthState.unlocked;
      _lastError = null;
      _safeNotify();
      return null;
    } on InvalidMasterPasswordException catch (e) {
      return e.message;
    } on FormatException catch (e) {
      return e.message;
    } catch (_) {
      return 'Backup konnte nicht importiert werden.';
    }
  }

  Future<String?> _persist(
    List<VaultFolder> nextFolders,
    List<VaultEntry> nextEntries,
    String errorMessage,
  ) async {
    final key = _sessionKey;
    if (key == null || key.isWiped) {
      lock();
      return 'Sitzung abgelaufen. Bitte erneut entsperren.';
    }
    try {
      await repository.saveVaultData(
        VaultData(folders: nextFolders, entries: nextEntries),
        key,
      );
      _folders = nextFolders;
      _entries = nextEntries;
      _lastError = null;
      _safeNotify();
      return null;
    } catch (_) {
      _lastError = errorMessage;
      _safeNotify();
      return errorMessage;
    }
  }

  /// Speichert einen Eintrag und protokolliert Passwort-Änderungen automatisch in [passwordHistory].
  Future<String?> saveEntry(VaultEntry entry) async {
    final candidate = List<VaultEntry>.from(_entries);
    final idx = candidate.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      final previous = candidate[idx];
      var updatedEntry = entry;
      if (previous.password.isNotEmpty && previous.password != entry.password) {
        final history = [
          PasswordHistoryItem(
            password: previous.password,
            changedAt: DateTime.now().toUtc(),
          ),
          ...previous.passwordHistory,
        ];
        updatedEntry = entry.copyWith(
          passwordHistory: history.take(maxHistoryLength).toList(),
        );
      } else if (entry.passwordHistory.isEmpty &&
          previous.passwordHistory.isNotEmpty) {
        updatedEntry = entry.copyWith(passwordHistory: previous.passwordHistory);
      }
      candidate[idx] = updatedEntry;
    } else {
      candidate.add(entry);
    }

    return _persist(
      _folders,
      candidate,
      'Speichern fehlgeschlagen (I/O-Fehler). Änderungen wurden verworfen.',
    );
  }

  Future<String?> toggleFavorite(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    final candidate = List<VaultEntry>.from(_entries);
    candidate[idx] = candidate[idx].copyWith(
      isFavorite: !candidate[idx].isFavorite,
    );
    return _persist(_folders, candidate, 'Favorit konnte nicht aktualisiert werden.');
  }

  /// Verschiebt einen Eintrag in den Papierkorb (Soft-Delete).
  Future<String?> softDeleteEntry(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    final candidate = List<VaultEntry>.from(_entries);
    candidate[idx] = candidate[idx].copyWith(
      deletedAt: DateTime.now().toUtc(),
    );
    return _persist(_folders, candidate, 'Verschieben in den Papierkorb fehlgeschlagen.');
  }

  Future<String?> restoreEntry(String id) async {
    final idx = _entries.indexWhere((e) => e.id == id);
    if (idx < 0) return null;
    final candidate = List<VaultEntry>.from(_entries);
    candidate[idx] = candidate[idx].copyWith(clearDeletedAt: true);
    return _persist(_folders, candidate, 'Wiederherstellen fehlgeschlagen.');
  }

  Future<String?> permanentlyDeleteEntry(String id) async {
    final candidate = _entries.where((e) => e.id != id).toList();
    return _persist(_folders, candidate, 'Endgültiges Löschen fehlgeschlagen.');
  }

  Future<String?> emptyTrash() async {
    final candidate = _entries.where((e) => !e.isDeleted).toList();
    return _persist(_folders, candidate, 'Papierkorb konnte nicht geleert werden.');
  }

  Future<String?> createFolder(String name, {String? parentId}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Ordnername darf nicht leer sein.';
    final folder = VaultFolder(
      id: 'fld_${DateTime.now().toUtc().microsecondsSinceEpoch}',
      name: trimmed,
      parentId: parentId,
    );
    final nextFolders = [..._folders, folder];
    return _persist(nextFolders, _entries, 'Ordner konnte nicht angelegt werden.');
  }

  /// Löscht einen Ordner und verschiebt enthaltene Unterordner & Einträge in dessen Elternordner.
  Future<String?> deleteFolder(String folderId) async {
    final idx = _folders.indexWhere((f) => f.id == folderId);
    if (idx < 0) return null;
    final parentId = _folders[idx].parentId;

    final nextFolders = _folders
        .where((f) => f.id != folderId)
        .map(
          (f) => f.parentId == folderId
              ? f.copyWith(parentId: parentId, clearParent: parentId == null)
              : f,
        )
        .toList();

    final nextEntries = _entries
        .map(
          (e) => e.folderId == folderId
              ? e.copyWith(folderId: parentId, clearFolder: parentId == null)
              : e,
        )
        .toList();

    return _persist(nextFolders, nextEntries, 'Ordner konnte nicht gelöscht werden.');
  }

  Future<String?> changeMasterPassword(String newMasterPassword) async {
    final oldKey = _sessionKey;
    if (oldKey == null || oldKey.isWiped) {
      lock();
      return 'Sitzung abgelaufen. Bitte erneut entsperren.';
    }
    try {
      final newKey = await repository.changeMasterPassword(
        VaultData(folders: _folders, entries: _entries),
        oldKey,
        newMasterPassword,
      );
      if (_isDisposed) {
        newKey.wipe();
        return null;
      }
      _sessionKey = newKey;
      _lastError = null;
      _safeNotify();
      return null;
    } catch (_) {
      const msg = 'Master-Passwort konnte nicht geändert werden.';
      _lastError = msg;
      _safeNotify();
      return msg;
    }
  }

  Future<({String? data, String? error})> exportBackup() async {
    try {
      final data = await repository.exportEncryptedBackup();
      return (data: data, error: null);
    } catch (_) {
      const msg = 'Backup-Export fehlgeschlagen.';
      _lastError = msg;
      _safeNotify();
      return (data: null, error: msg);
    }
  }

  void _wipeMemoryOnly() {
    _sessionKey?.wipe();
    _sessionKey = null;
    _folders = const [];
    _entries = const [];
  }

  void lock() {
    _wipeMemoryOnly();
    if (_authState == VaultAuthState.unlocked) {
      _authState = VaultAuthState.locked;
      _safeNotify();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _wipeMemoryOnly();
    super.dispose();
  }
}
