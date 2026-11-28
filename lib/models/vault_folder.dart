class VaultFolder {
  final String id;
  final String name;
  final String? parentId;

  const VaultFolder({
    required this.id,
    required this.name,
    this.parentId,
  });

  VaultFolder copyWith({
    String? id,
    String? name,
    String? parentId,
    bool clearParent = false,
  }) {
    return VaultFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      parentId: clearParent ? null : (parentId ?? this.parentId),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'parentId': parentId,
      };

  factory VaultFolder.fromJson(Map<String, dynamic> json) => VaultFolder(
        id: json['id'] as String,
        name: json['name'] as String,
        parentId: json['parentId'] as String?,
      );
}
