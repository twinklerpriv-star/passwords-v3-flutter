import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../controllers/vault_controller.dart';
import '../models/vault_entry.dart';
import '../models/vault_folder.dart';
import '../widgets/backup_dialogs.dart';
import '../widgets/change_master_dialog.dart';
import '../widgets/folder_breadcrumb_bar.dart';
import '../widgets/security_health_sheet.dart';
import '../widgets/trash_sheet.dart';
import '../widgets/vault_entry_card.dart';
import 'entry_editor_sheet.dart';

class VaultScreen extends StatefulWidget {
  final VaultController controller;

  const VaultScreen({super.key, required this.controller});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final _searchController = TextEditingController();
  final Set<String> _revealedIds = {};
  String? _currentFolderId;
  String? _selectedTag;
  bool _favoritesOnly = false;
  Timer? _clipboardTimer;
  String? _lastCopiedValue;

  @override
  void dispose() {
    _searchController.dispose();
    _clipboardTimer?.cancel();
    super.dispose();
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  Future<void> _copyWithAutoClear(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    _lastCopiedValue = value;
    _clipboardTimer?.cancel();
    _clipboardTimer = Timer(const Duration(seconds: 30), () async {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current?.text == _lastCopiedValue) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    });
    _showSnack('$label kopiert (Zwischenablage wird in 30s geleert)');
  }

  void _openEditor([VaultEntry? entry]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => EntryEditorSheet(
        existingEntry: entry,
        initialFolderId: _currentFolderId,
        folders: widget.controller.folders,
        onSave: widget.controller.saveEntry,
        onSoftDelete: (id) async {
          final err = await widget.controller.softDeleteEntry(id);
          if (err == null) _showSnack('In Papierkorb verschoben.');
          return err;
        },
      ),
    );
  }

  Future<void> _openCreateFolderDialog() async {
    await showDialog<bool>(
      context: context,
      builder: (_) => CreateFolderDialog(
        onCreate: (name) =>
            widget.controller.createFolder(name, parentId: _currentFolderId),
      ),
    );
  }

  Future<void> _deleteFolder(VaultFolder folder) async {
    final err = await widget.controller.deleteFolder(folder.id);
    if (err != null) {
      _showSnack(err);
    } else if (_currentFolderId == folder.id) {
      setState(() => _currentFolderId = folder.parentId);
    }
  }

  void _openHealthSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SecurityHealthSheet(
        report: widget.controller.computeHealthReport(),
        onOpenEntry: _openEditor,
      ),
    );
  }

  void _openTrashSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F172A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => TrashSheet(
        trashEntries: widget.controller.trashEntries,
        onRestore: widget.controller.restoreEntry,
        onPermanentDelete: widget.controller.permanentlyDeleteEntry,
        onEmptyTrash: widget.controller.emptyTrash,
      ),
    );
  }

  Future<void> _openChangeMasterDialog() async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => ChangeMasterDialog(
        onSubmit: widget.controller.changeMasterPassword,
      ),
    );
    if (changed == true) _showSnack('Master-Passwort neu verschlüsselt.');
  }

  Future<void> _openExportBackupDialog() async {
    final res = await widget.controller.exportBackup();
    if (!mounted) return;
    if (res.error != null || res.data == null) {
      _showSnack(res.error ?? 'Backup-Export fehlgeschlagen.');
      return;
    }
    final copied = await showDialog<bool>(
      context: context,
      builder: (_) => ExportBackupDialog(encryptedJson: res.data!),
    );
    if (copied == true) _showSnack('Verschlüsseltes Backup kopiert.');
  }

  List<VaultEntry> _filteredAndSortedEntries() {
    final query = _searchController.text.trim().toLowerCase();
    final isSearching = query.isNotEmpty || _selectedTag != null || _favoritesOnly;

    final list = widget.controller.activeEntries.where((e) {
      if (!isSearching && e.folderId != _currentFolderId) return false;
      if (_favoritesOnly && !e.isFavorite) return false;
      if (_selectedTag != null && !e.tags.contains(_selectedTag)) return false;
      if (query.isNotEmpty) {
        final match = e.title.toLowerCase().contains(query) ||
            e.username.toLowerCase().contains(query) ||
            e.tags.any((t) => t.toLowerCase().contains(query));
        if (!match) return false;
      }
      return true;
    }).toList();

    // Favoriten immer oben anpinnen, danach alphabetisch
    list.sort((a, b) {
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredAndSortedEntries();
    final tags = widget.controller.allTags;
    final trashCount = widget.controller.trashEntries.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Passwort-Tresor v3'),
        actions: [
          IconButton(
            key: const Key('vault_health_button'),
            tooltip: 'Sicherheits-Dashboard',
            icon: const Icon(Icons.health_and_safety_outlined),
            onPressed: _openHealthSheet,
          ),
          IconButton(
            key: const Key('vault_trash_button'),
            tooltip: 'Papierkorb ($trashCount)',
            icon: Badge(
              isLabelVisible: trashCount > 0,
              label: Text('$trashCount'),
              child: const Icon(Icons.delete_outline),
            ),
            onPressed: _openTrashSheet,
          ),
          IconButton(
            key: const Key('vault_lock_button'),
            tooltip: 'Tresor sperren',
            icon: const Icon(Icons.lock_outline),
            onPressed: widget.controller.lock,
          ),
          PopupMenuButton<String>(
            key: const Key('vault_menu_button'),
            onSelected: (v) {
              if (v == 'change_master') _openChangeMasterDialog();
              if (v == 'export_backup') _openExportBackupDialog();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'change_master',
                child: Row(
                  children: [
                    Icon(Icons.key_outlined, size: 18),
                    SizedBox(width: 8),
                    Flexible(child: Text('Master-Passwort ändern')),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'export_backup',
                child: Row(
                  children: [
                    Icon(Icons.download_outlined, size: 18),
                    SizedBox(width: 8),
                    Flexible(child: Text('Verschlüsseltes Backup')),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: TextField(
              key: const Key('vault_search_field'),
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Suchen (Titel, Benutzer oder #Tag)...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: const Color(0xFF161F30),
                isDense: true,
              ),
            ),
          ),
          FolderBreadcrumbBar(
            breadcrumbPath: widget.controller.folderPath(_currentFolderId),
            childFolders: widget.controller.childFolders(_currentFolderId),
            onSelectFolder: (id) => setState(() => _currentFolderId = id),
            onCreateFolder: _openCreateFolderDialog,
            onDeleteFolder: _deleteFolder,
          ),
          if (tags.isNotEmpty || _favoritesOnly)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: Row(
                children: [
                  FilterChip(
                    key: const Key('filter_favorites_chip'),
                    avatar: const Icon(Icons.star, size: 16, color: Colors.amber),
                    label: const Text('Favoriten'),
                    selected: _favoritesOnly,
                    onSelected: (v) => setState(() => _favoritesOnly = v),
                  ),
                  const SizedBox(width: 6),
                  for (final tag in tags) ...[
                    FilterChip(
                      label: Text('#$tag'),
                      selected: _selectedTag == tag,
                      onSelected: (sel) =>
                          setState(() => _selectedTag = sel ? tag : null),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text(
                      'Keine Einträge in dieser Ansicht.\nTippen Sie auf + Neu zum Anlegen.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white60),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: filtered.length,
                    itemBuilder: (_, index) {
                      final entry = filtered[index];
                      final isRevealed = _revealedIds.contains(entry.id);
                      return VaultEntryCard(
                        entry: entry,
                        isRevealed: isRevealed,
                        onTap: () => _openEditor(entry),
                        onToggleFavorite: () =>
                            widget.controller.toggleFavorite(entry.id),
                        onToggleReveal: () => setState(() {
                          isRevealed
                              ? _revealedIds.remove(entry.id)
                              : _revealedIds.add(entry.id);
                        }),
                        onCopyPassword: () =>
                            _copyWithAutoClear('Passwort', entry.password),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('vault_add_button'),
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add),
        label: const Text('Neu'),
      ),
    );
  }
}
