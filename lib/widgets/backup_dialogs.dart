import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class ImportBackupDialog extends StatefulWidget {
  final Future<String?> Function(String backupJson, String password) onImport;

  const ImportBackupDialog({super.key, required this.onImport});

  @override
  State<ImportBackupDialog> createState() => _ImportBackupDialogState();
}

class _ImportBackupDialogState extends State<ImportBackupDialog> {
  final _jsonController = TextEditingController();
  final _passController = TextEditingController();
  String? _errorText;
  bool _importing = false;

  @override
  void dispose() {
    _jsonController.dispose();
    _passController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_importing) return;
    setState(() {
      _importing = true;
      _errorText = null;
    });
    final err = await widget.onImport(
      _jsonController.text.trim(),
      _passController.text,
    );
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _importing = false;
        _errorText = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verschlüsseltes Backup importieren'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _jsonController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Backup-JSON einfügen',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _passController,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'Master-Passwort des Backups',
                border: const OutlineInputBorder(),
                errorText: _errorText,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _importing ? null : () => Navigator.of(context).pop(false),
          child: const Text('Abbrechen'),
        ),
        FilledButton(
          onPressed: _importing ? null : _submit,
          child: const Text('Importieren'),
        ),
      ],
    );
  }
}

class ExportBackupDialog extends StatelessWidget {
  final String encryptedJson;

  const ExportBackupDialog({super.key, required this.encryptedJson});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verschlüsseltes Backup'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Dieser Container ist vollständig AES-256-GCM verschlüsselt und nur mit Ihrem Master-Passwort lesbar:',
            style: TextStyle(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(maxHeight: 160),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white24),
            ),
            child: SingleChildScrollView(
              child: SelectableText(
                encryptedJson,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Schließen'),
        ),
        FilledButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: encryptedJson));
            if (context.mounted) Navigator.of(context).pop(true);
          },
          icon: const Icon(Icons.copy),
          label: const Text('Kopieren'),
        ),
      ],
    );
  }
}
