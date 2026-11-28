import 'dart:convert';

enum VaultEntryType { login, note, card }

class PasswordHistoryItem {
  final String password;
  final DateTime changedAt;

  const PasswordHistoryItem({
    required this.password,
    required this.changedAt,
  });

  Map<String, dynamic> toJson() => {
        'password': password,
        'changedAt': changedAt.toIso8601String(),
      };

  factory PasswordHistoryItem.fromJson(Map<String, dynamic> json) =>
      PasswordHistoryItem(
        password: json['password'] as String,
        changedAt: DateTime.parse(json['changedAt'] as String),
      );
}

class VaultEntry {
  final String id;
  final VaultEntryType type;
  final String title;
  final String username;
  final String password;
  final String url;
  final String notes;
  final String? folderId;
  final bool isFavorite;
  final List<String> tags;
  final Map<String, String> customFields;
  final List<PasswordHistoryItem> passwordHistory;
  final DateTime? deletedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VaultEntry({
    required this.id,
    this.type = VaultEntryType.login,
    required this.title,
    required this.username,
    required this.password,
    this.url = '',
    this.notes = '',
    this.folderId,
    this.isFavorite = false,
    this.tags = const [],
    this.customFields = const {},
    this.passwordHistory = const [],
    this.deletedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isDeleted => deletedAt != null;

  VaultEntry copyWith({
    String? id,
    VaultEntryType? type,
    String? title,
    String? username,
    String? password,
    String? url,
    String? notes,
    String? folderId,
    bool clearFolder = false,
    bool? isFavorite,
    List<String>? tags,
    Map<String, String>? customFields,
    List<PasswordHistoryItem>? passwordHistory,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return VaultEntry(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      username: username ?? this.username,
      password: password ?? this.password,
      url: url ?? this.url,
      notes: notes ?? this.notes,
      folderId: clearFolder ? null : (folderId ?? this.folderId),
      isFavorite: isFavorite ?? this.isFavorite,
      tags: tags ?? this.tags,
      customFields: customFields ?? this.customFields,
      passwordHistory: passwordHistory ?? this.passwordHistory,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'username': username,
        'password': password,
        'url': url,
        'notes': notes,
        'folderId': folderId,
        'isFavorite': isFavorite,
        'tags': tags,
        'customFields': customFields,
        'passwordHistory': passwordHistory.map((h) => h.toJson()).toList(),
        'deletedAt': deletedAt?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory VaultEntry.fromJson(Map<String, dynamic> json) {
    final typeName = (json['type'] as String?) ?? 'login';
    final entryType = VaultEntryType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => VaultEntryType.login,
    );
    final rawTags = (json['tags'] as List<dynamic>?) ?? const [];
    final rawCustom =
        (json['customFields'] as Map<String, dynamic>?) ?? const {};
    final rawHistory = (json['passwordHistory'] as List<dynamic>?) ?? const [];

    return VaultEntry(
      id: json['id'] as String,
      type: entryType,
      title: json['title'] as String,
      username: (json['username'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
      url: (json['url'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      folderId: json['folderId'] as String?,
      isFavorite: (json['isFavorite'] as bool?) ?? false,
      tags: rawTags.map((e) => e.toString()).toList(),
      customFields: rawCustom.map((k, v) => MapEntry(k, v.toString())),
      passwordHistory: rawHistory
          .map((h) => PasswordHistoryItem.fromJson(h as Map<String, dynamic>))
          .toList(),
      deletedAt: json['deletedAt'] != null
          ? DateTime.parse(json['deletedAt'] as String)
          : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  static String encodeList(List<VaultEntry> entries) =>
      jsonEncode(entries.map((e) => e.toJson()).toList());

  static List<VaultEntry> decodeList(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map((item) => VaultEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
