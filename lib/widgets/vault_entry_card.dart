import 'package:material_ui/material_ui.dart';
import '../models/vault_entry.dart';

class VaultEntryCard extends StatelessWidget {
  final VaultEntry entry;
  final bool isRevealed;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopyPassword;

  const VaultEntryCard({
    super.key,
    required this.entry,
    required this.isRevealed,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onToggleReveal,
    required this.onCopyPassword,
  });

  IconData _typeIcon(VaultEntryType type) {
    switch (type) {
      case VaultEntryType.note:
        return Icons.sticky_note_2_outlined;
      case VaultEntryType.card:
        return Icons.credit_card_outlined;
      case VaultEntryType.login:
        return Icons.vpn_key_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasPassword = entry.password.isNotEmpty;

    return Card(
      color: const Color(0xFF161F30),
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Color(0xFF283548)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF00E5FF).withValues(alpha: 0.15),
          child: Icon(
            _typeIcon(entry.type),
            color: const Color(0xFF00E5FF),
            size: 20,
          ),
        ),
        title: Text(
          entry.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (entry.username.isNotEmpty) Text(entry.username),
            if (hasPassword)
              Text(
                isRevealed ? entry.password : '••••••••••••',
                style: const TextStyle(
                  fontFamily: 'monospace',
                  color: Colors.white70,
                ),
              ),
            if (entry.tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Wrap(
                  spacing: 4,
                  children: [
                    for (final tag in entry.tags)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00E5FF).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '#$tag',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF00E5FF),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('fav_btn_${entry.id}'),
              visualDensity: VisualDensity.compact,
              icon: Icon(
                entry.isFavorite ? Icons.star : Icons.star_border,
                color: entry.isFavorite ? Colors.amber : Colors.white38,
                size: 20,
              ),
              onPressed: onToggleFavorite,
            ),
            if (hasPassword) ...[
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  isRevealed
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                ),
                onPressed: onToggleReveal,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.copy_outlined, size: 20),
                onPressed: onCopyPassword,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
