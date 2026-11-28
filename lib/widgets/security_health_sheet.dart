import 'package:material_ui/material_ui.dart';
import '../models/vault_entry.dart';
import '../services/password_health_service.dart';

class SecurityHealthSheet extends StatelessWidget {
  final PasswordHealthReport report;
  final ValueChanged<VaultEntry> onOpenEntry;

  const SecurityHealthSheet({
    super.key,
    required this.report,
    required this.onOpenEntry,
  });

  Color _scoreColor(int score) {
    if (score >= 80) return Colors.lightGreen;
    if (score >= 50) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    final score = report.healthScore;
    final color = _scoreColor(score);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Sicherheits-Dashboard',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Chip(
                    label: Text(
                      'Score: $score%',
                      style: TextStyle(color: color, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: score / 100,
                backgroundColor: Colors.white12,
                color: color,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 16),
              _buildSection(
                context,
                title: 'Schwache Passwörter (${report.weakEntries.length})',
                icon: Icons.warning_amber_rounded,
                color: Colors.redAccent,
                entries: report.weakEntries,
              ),
              _buildSection(
                context,
                title: 'Wiederverwendete Passwörter (${report.reusedEntries.length})',
                icon: Icons.copy_all_outlined,
                color: Colors.orangeAccent,
                entries: report.reusedEntries,
              ),
              _buildSection(
                context,
                title: 'Alte Passwörter > 180 Tage (${report.oldEntries.length})',
                icon: Icons.history_toggle_off,
                color: Colors.amber,
                entries: report.oldEntries,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required List<VaultEntry> entries,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(title, style: TextStyle(fontWeight: FontWeight.w600, color: color)),
            ],
          ),
          if (entries.isEmpty)
            const Padding(
              padding: EdgeInsets.only(left: 24, top: 4),
              child: Text(
                'Keine Auffälligkeiten.',
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
            )
          else
            for (final entry in entries)
              ListTile(
                dense: true,
                contentPadding: const EdgeInsets.only(left: 24),
                title: Text(entry.title),
                subtitle: Text(entry.username),
                trailing: const Icon(Icons.edit_outlined, size: 18),
                onTap: () {
                  Navigator.of(context).pop();
                  onOpenEntry(entry);
                },
              ),
        ],
      ),
    );
  }
}
