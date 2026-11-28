import 'package:material_ui/material_ui.dart';
import '../models/vault_folder.dart';

class FolderBreadcrumbBar extends StatelessWidget {
  final List<VaultFolder> breadcrumbPath;
  final List<VaultFolder> childFolders;
  final ValueChanged<String?> onSelectFolder;
  final VoidCallback onCreateFolder;
  final ValueChanged<VaultFolder> onDeleteFolder;

  const FolderBreadcrumbBar({
    super.key,
    required this.breadcrumbPath,
    required this.childFolders,
    required this.onSelectFolder,
    required this.onCreateFolder,
    required this.onDeleteFolder,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Breadcrumb-Pfad: Tresor › Privat › Finanzen
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              InkWell(
                key: const Key('breadcrumb_root'),
                onTap: () => onSelectFolder(null),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.home_outlined, size: 16, color: Color(0xFF00E5FF)),
                      const SizedBox(width: 4),
                      Text(
                        'Tresor',
                        style: TextStyle(
                          fontWeight: breadcrumbPath.isEmpty
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: breadcrumbPath.isEmpty
                              ? const Color(0xFF00E5FF)
                              : Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              for (int i = 0; i < breadcrumbPath.length; i++) ...[
                const Icon(Icons.chevron_right, size: 16, color: Colors.white38),
                InkWell(
                  onTap: () => onSelectFolder(breadcrumbPath[i].id),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      breadcrumbPath[i].name,
                      style: TextStyle(
                        fontWeight: i == breadcrumbPath.length - 1
                            ? FontWeight.bold
                            : FontWeight.normal,
                        color: i == breadcrumbPath.length - 1
                            ? const Color(0xFF00E5FF)
                            : Colors.white70,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Unterordner-Zeile + "+ Ordner"-Chip
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (final folder in childFolders) ...[
                InputChip(
                  key: Key('folder_chip_${folder.id}'),
                  avatar: const Icon(Icons.folder_outlined, size: 16, color: Color(0xFF00E5FF)),
                  label: Text(folder.name),
                  onPressed: () => onSelectFolder(folder.id),
                  onDeleted: () => onDeleteFolder(folder),
                  deleteIconColor: Colors.white38,
                ),
                const SizedBox(width: 8),
              ],
              ActionChip(
                key: const Key('add_folder_chip'),
                avatar: const Icon(Icons.create_new_folder_outlined, size: 16),
                label: const Text('Ordner'),
                onPressed: onCreateFolder,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class CreateFolderDialog extends StatefulWidget {
  final Future<String?> Function(String name) onCreate;

  const CreateFolderDialog({super.key, required this.onCreate});

  @override
  State<CreateFolderDialog> createState() => _CreateFolderDialogState();
}

class _CreateFolderDialogState extends State<CreateFolderDialog> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final err = await widget.onCreate(_ctrl.text);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _saving = false;
        _error = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Neuer Ordner'),
      content: TextField(
        key: const Key('create_folder_field'),
        controller: _ctrl,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          labelText: 'Ordnername (z. B. Finanzen)',
          border: const OutlineInputBorder(),
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          key: const Key('create_folder_submit'),
          onPressed: _saving ? null : _submit,
          child: const Text('Anlegen'),
        ),
      ],
    );
  }
}
