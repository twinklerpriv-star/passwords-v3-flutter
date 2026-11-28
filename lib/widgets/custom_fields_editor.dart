import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/vault_entry.dart';

class CustomFieldsEditor extends StatefulWidget {
  final Map<String, String> fields;
  final ValueChanged<Map<String, String>> onChanged;
  final List<PasswordHistoryItem> passwordHistory;

  const CustomFieldsEditor({
    super.key,
    required this.fields,
    required this.onChanged,
    this.passwordHistory = const [],
  });

  @override
  State<CustomFieldsEditor> createState() => _CustomFieldsEditorState();
}

class _CustomFieldsEditorState extends State<CustomFieldsEditor> {
  final _keyCtrl = TextEditingController();
  final _valCtrl = TextEditingController();

  @override
  void dispose() {
    _keyCtrl.dispose();
    _valCtrl.dispose();
    super.dispose();
  }

  void _addField() {
    final k = _keyCtrl.text.trim();
    final v = _valCtrl.text.trim();
    if (k.isEmpty || v.isEmpty) return;
    final updated = Map<String, String>.from(widget.fields)..[k] = v;
    _keyCtrl.clear();
    _valCtrl.clear();
    widget.onChanged(updated);
  }

  void _removeField(String key) {
    final updated = Map<String, String>.from(widget.fields)..remove(key);
    widget.onChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Text(
          'Benutzerdefinierte Felder',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white70),
        ),
        for (final entry in widget.fields.entries)
          ListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text(entry.key, style: const TextStyle(fontSize: 13)),
            subtitle: Text(entry.value, style: const TextStyle(fontFamily: 'monospace')),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => _removeField(entry.key),
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('custom_field_key'),
                controller: _keyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Feldname',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                key: const Key('custom_field_val'),
                controller: _valCtrl,
                decoration: const InputDecoration(
                  labelText: 'Wert',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            IconButton(
              key: const Key('custom_field_add'),
              icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00E5FF)),
              onPressed: _addField,
            ),
          ],
        ),
        if (widget.passwordHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Passwort-Verlauf (${widget.passwordHistory.length})',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            children: [
              for (final item in widget.passwordHistory)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.password,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                  subtitle: Text(
                    item.changedAt.toLocal().toString().substring(0, 16),
                    style: const TextStyle(fontSize: 11),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.copy, size: 16),
                    onPressed: () =>
                        Clipboard.setData(ClipboardData(text: item.password)),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
