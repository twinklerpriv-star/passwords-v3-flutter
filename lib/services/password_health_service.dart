import '../models/vault_entry.dart';
import 'vault_crypto_service.dart';

class PasswordHealthReport {
  final int totalEvaluated;
  final List<VaultEntry> weakEntries;
  final List<VaultEntry> reusedEntries;
  final List<VaultEntry> oldEntries;

  const PasswordHealthReport({
    required this.totalEvaluated,
    required this.weakEntries,
    required this.reusedEntries,
    required this.oldEntries,
  });

  /// Berechnet einen Gesundheits-Score von 0 bis 100.
  int get healthScore {
    if (totalEvaluated == 0) return 100;
    final issueIds = <String>{
      ...weakEntries.map((e) => e.id),
      ...reusedEntries.map((e) => e.id),
      ...oldEntries.map((e) => e.id),
    };
    final healthy = totalEvaluated - issueIds.length;
    return ((healthy / totalEvaluated) * 100).round().clamp(0, 100);
  }
}

class PasswordHealthService {
  static const int oldThresholdDays = 180;

  PasswordHealthReport analyze(
    List<VaultEntry> entries, {
    DateTime? now,
  }) {
    final reference = (now ?? DateTime.now()).toUtc();
    // Nur aktive Einträge mit nicht-leerem Passwort bewerten
    final active = entries
        .where((e) => !e.isDeleted && e.password.isNotEmpty)
        .toList();

    final weak = <VaultEntry>[];
    final old = <VaultEntry>[];
    final passwordCounts = <String, int>{};

    for (final e in active) {
      passwordCounts[e.password] = (passwordCounts[e.password] ?? 0) + 1;
      if (VaultCryptoService.evaluateStrength(e.password) <= 1) {
        weak.add(e);
      }
      if (reference.difference(e.updatedAt.toUtc()).inDays >= oldThresholdDays) {
        old.add(e);
      }
    }

    final reused = active
        .where((e) => (passwordCounts[e.password] ?? 0) > 1)
        .toList();

    return PasswordHealthReport(
      totalEvaluated: active.length,
      weakEntries: weak,
      reusedEntries: reused,
      oldEntries: old,
    );
  }
}
