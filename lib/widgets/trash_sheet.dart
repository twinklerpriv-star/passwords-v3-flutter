import 'package:material_ui/material_ui.dart';
import '../models/vault_entry.dart';

class TrashSheet extends StatelessWidget {
  final List<VaultEntry> trashEntries;
  final Future<String?> Function(String id) onRestore;
  final Future<String?> Function(String id) onPermanentDelete;
  final Future<String?> Function() onEmptyTrash;

  const TrashSheet({
    super.key,
    required this.trashEntries,
    required this.onRestore,
    required this.onPermanentDelete,
    required this.onEmptyTrash,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Papierkorb (${trashEntries.length})',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (trashEntries.isNotEmpty)
                  TextButton.icon(
                    key: const Key('empty_trash_button'),
                    onPressed: () async {
                      await onEmptyTrash();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: const Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
                    label: const Text('Leeren', style: TextStyle(color: Colors.redAccent)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (trashEntries.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Der Papierkorb ist leer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: trashEntries.length,
                  itemBuilder: (_, index) {
                    final entry = trashEntries[index];
                    return ListTile(
                      title: Text(entry.title),
                      subtitle: Text(entry.username),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            key: Key('trash_restore_${entry.id}'),
                            tooltip: 'Wiederherstellen',
                            icon: const Icon(Icons.restore, color: Color(0xFF00E5FF)),
                            onPressed: () async {
                              await onRestore(entry.id);
                              if (context.mounted) Navigator.of(context).pop();
                            },
                          ),
                          IconButton(
                            key: Key('trash_delete_${entry.id}'),
                            tooltip: 'Endgültig löschen',
                            icon: const Icon(Icons.delete_forever, color: Colors.redAccent),
                            onPressed: () async {
                              await onPermanentDelete(entry.id);
                              if (context.mounted) Navigator.of(context).pop();
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
