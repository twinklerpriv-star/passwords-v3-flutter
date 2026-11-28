import 'package:material_ui/material_ui.dart';
import '../models/vault_entry.dart';
import '../models/vault_folder.dart';
import '../widgets/custom_fields_editor.dart';
import '../widgets/password_generator_panel.dart';
import '../widgets/password_strength_bar.dart';

class EntryEditorSheet extends StatefulWidget {
  final VaultEntry? existingEntry;
  final String? initialFolderId;
  final List<VaultFolder> folders;
  final Future<String?> Function(VaultEntry entry) onSave;
  final Future<String?> Function(String id)? onSoftDelete;

  const EntryEditorSheet({
    super.key,
    this.existingEntry,
    this.initialFolderId,
    required this.folders,
    required this.onSave,
    this.onSoftDelete,
  });

  @override
  State<EntryEditorSheet> createState() => _EntryEditorSheetState();
}

class _EntryEditorSheetState extends State<EntryEditorSheet> {
  final _formKey = GlobalKey<FormState>();

  late VaultEntryType _type;
  late String? _selectedFolderId;
  late bool _isFavorite;
  late Map<String, String> _customFields;

  late final TextEditingController _titleController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;
  late final TextEditingController _urlController;
  late final TextEditingController _notesController;
  late final TextEditingController _tagsController;

  bool _obscurePassword = true;
  bool _showGenerator = false;
  bool _isSaving = false;
  String? _ioError;

  @override
  void initState() {
    super.initState();
    final e = widget.existingEntry;
    _type = e?.type ?? VaultEntryType.login;
    _selectedFolderId = e != null ? e.folderId : widget.initialFolderId;
    _isFavorite = e?.isFavorite ?? false;
    _customFields = Map<String, String>.from(e?.customFields ?? const {});

    _titleController = TextEditingController(text: e?.title ?? '');
    _usernameController = TextEditingController(text: e?.username ?? '');
    _passwordController = TextEditingController(text: e?.password ?? '');
    _urlController = TextEditingController(text: e?.url ?? '');
    _notesController = TextEditingController(text: e?.notes ?? '');
    _tagsController = TextEditingController(text: (e?.tags ?? const []).join(', '));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _urlController.dispose();
    _notesController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  List<String> _parseTags() => _tagsController.text
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toSet()
      .toList();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() {
      _isSaving = true;
      _ioError = null;
    });
    final now = DateTime.now().toUtc();
    final existing = widget.existingEntry;
    final entry = VaultEntry(
      id: existing?.id ?? now.microsecondsSinceEpoch.toString(),
      type: _type,
      title: _titleController.text.trim(),
      username: _usernameController.text.trim(),
      password: _passwordController.text,
      url: _urlController.text.trim(),
      notes: _notesController.text.trim(),
      folderId: _selectedFolderId,
      isFavorite: _isFavorite,
      tags: _parseTags(),
      customFields: _customFields,
      passwordHistory: existing?.passwordHistory ?? const [],
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    final err = await widget.onSave(entry);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _isSaving = false;
        _ioError = err;
      });
    }
  }

  Future<void> _moveToTrash() async {
    if (widget.existingEntry == null || widget.onSoftDelete == null) return;
    final err = await widget.onSoftDelete!(widget.existingEntry!.id);
    if (!mounted) return;
    if (err == null) {
      Navigator.of(context).pop();
    } else {
      setState(() => _ioError = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingEntry != null;
    final isNote = _type == VaultEntryType.note;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEditing ? 'Eintrag bearbeiten' : 'Neuer Eintrag',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Favorit',
                        icon: Icon(
                          _isFavorite ? Icons.star : Icons.star_border,
                          color: _isFavorite ? Colors.amber : Colors.white54,
                        ),
                        onPressed: () => setState(() => _isFavorite = !_isFavorite),
                      ),
                      if (isEditing && widget.onSoftDelete != null)
                        IconButton(
                          key: const Key('editor_delete_button'),
                          tooltip: 'In Papierkorb verschieben',
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          onPressed: _moveToTrash,
                        ),
                    ],
                  ),
                ],
              ),
              if (_ioError != null) ...[
                const SizedBox(height: 6),
                Text(_ioError!, style: const TextStyle(color: Colors.redAccent)),
              ],
              const SizedBox(height: 10),
              SegmentedButton<VaultEntryType>(
                segments: const [
                  ButtonSegment(value: VaultEntryType.login, label: Text('Login')),
                  ButtonSegment(value: VaultEntryType.note, label: Text('Notiz')),
                  ButtonSegment(value: VaultEntryType.card, label: Text('Karte')),
                ],
                selected: {_type},
                onSelectionChanged: (sel) => setState(() => _type = sel.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('editor_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Titel / Name *',
                  prefixIcon: Icon(Icons.label_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Titel erforderlich' : null,
              ),
              if (!isNote) ...[
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('editor_username_field'),
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: _type == VaultEntryType.card
                        ? 'Kartennummer / Inhaber *'
                        : 'Benutzername / E-Mail *',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Angabe erforderlich'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('editor_password_field'),
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: _type == VaultEntryType.card ? 'PIN / CVV *' : 'Passwort *',
                    prefixIcon: const Icon(Icons.password_outlined),
                    border: const OutlineInputBorder(),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Passwort-Generator',
                          icon: Icon(
                            Icons.auto_fix_high,
                            color: _showGenerator
                                ? const Color(0xFF00E5FF)
                                : Colors.white70,
                          ),
                          onPressed: () =>
                              setState(() => _showGenerator = !_showGenerator),
                        ),
                        IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ],
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Passwort erforderlich' : null,
                ),
                if (_passwordController.text.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  PasswordStrengthBar(
                    password: _passwordController.text,
                    showProgressBar: false,
                  ),
                ],
                if (_showGenerator)
                  PasswordGeneratorPanel(
                    onGenerated: (pwd) => setState(() {
                      _passwordController.text = pwd;
                      _obscurePassword = false;
                    }),
                  ),
                const SizedBox(height: 10),
                TextFormField(
                  key: const Key('editor_url_field'),
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'URL / Webseite (optional)',
                    prefixIcon: Icon(Icons.link),
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String?>(
                initialValue: widget.folders.any((f) => f.id == _selectedFolderId)
                    ? _selectedFolderId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Ordner',
                  prefixIcon: Icon(Icons.folder_outlined),
                  border: OutlineInputBorder(),
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Tresor (Stammordner)'),
                  ),
                  for (final f in widget.folders)
                    DropdownMenuItem<String?>(
                      value: f.id,
                      child: Text(f.name),
                    ),
                ],
                onChanged: (v) => setState(() => _selectedFolderId = v),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('editor_tags_field'),
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (kommagetrennt, z. B. wichtig, privat)',
                  prefixIcon: Icon(Icons.tag),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextFormField(
                key: const Key('editor_notes_field'),
                controller: _notesController,
                maxLines: isNote ? 4 : 2,
                decoration: const InputDecoration(
                  labelText: 'Notizen',
                  prefixIcon: Icon(Icons.notes),
                  border: OutlineInputBorder(),
                ),
              ),
              CustomFieldsEditor(
                fields: _customFields,
                onChanged: (next) => setState(() => _customFields = next),
                passwordHistory: widget.existingEntry?.passwordHistory ?? const [],
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                key: const Key('editor_save_button'),
                onPressed: _isSaving ? null : _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(isEditing ? 'Änderungen speichern' : 'Speichern'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
