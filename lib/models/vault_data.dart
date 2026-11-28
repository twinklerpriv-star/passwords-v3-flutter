import 'dart:convert';
import 'vault_entry.dart';
import 'vault_folder.dart';

/// Vollständiger Tresor-Inhalt (Ordner + Einträge) mit Rückwärtskompatibilität
/// für ältere reine Listen-Payloads.
class VaultData {
  static const int currentSchemaVersion = 2;

  final List<VaultFolder> folders;
  final List<VaultEntry> entries;

  const VaultData({
    this.folders = const [],
    this.entries = const [],
  });

  String encode() => jsonEncode({
        'schemaVersion': currentSchemaVersion,
        'folders': folders.map((f) => f.toJson()).toList(),
        'entries': entries.map((e) => e.toJson()).toList(),
      });

  factory VaultData.decode(String rawJson) {
    final decoded = jsonDecode(rawJson);
    // Rückwärtskompatibel zu v3.0-Listenformat
    if (decoded is List<dynamic>) {
      return VaultData(
        entries: decoded
            .map((item) => VaultEntry.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
    }
    if (decoded is Map<String, dynamic>) {
      final rawFolders = (decoded['folders'] as List<dynamic>?) ?? const [];
      final rawEntries = (decoded['entries'] as List<dynamic>?) ?? const [];
      return VaultData(
        folders: rawFolders
            .map((f) => VaultFolder.fromJson(f as Map<String, dynamic>))
            .toList(),
        entries: rawEntries
            .map((e) => VaultEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }
    throw const FormatException('Ungültige Tresor-Datenstruktur.');
  }
}
