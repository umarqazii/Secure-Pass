class VaultEntryModel {
  String? id; // Firestore Document ID
  String category; // e.g., "Socials"
  String title;    // e.g., "Facebook Primary"
  List<VaultField> fields;
  DateTime createdAt;

  VaultEntryModel({
    this.id,
    required this.category,
    required this.title,
    required this.fields,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'category': category,
      'title': title,
      'fields': fields.map((f) => f.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory VaultEntryModel.fromMap(Map<String, dynamic> map, String id) {
    return VaultEntryModel(
      id: id,
      category: map['category'] ?? 'Uncategorized',
      title: map['title'] ?? 'Untitled',
      fields: List<VaultField>.from(
        (map['fields'] as List? ?? []).map((x) => VaultField.fromMap(x)),
      ),
      createdAt: DateTime.tryParse(map['createdAt'] ?? '') ?? DateTime.now(),
    );
  }
}

class VaultField {
  String label;      // e.g., "Username", "Password"
  String value;      // The actual data (Plaintext OR Ciphertext)
  bool isEncrypted;  // The toggle
  bool isHidden;     // UI Only: Should it be obscured (***) by default?

  VaultField({
    required this.label,
    required this.value,
    this.isEncrypted = false,
    this.isHidden = false,
  });

  Map<String, dynamic> toMap() => {
    'label': label,
    'value': value,
    'isEncrypted': isEncrypted,
    'isHidden': isHidden,
  };

  factory VaultField.fromMap(Map<String, dynamic> map) => VaultField(
    label: map['label'] ?? '',
    value: map['value'] ?? '',
    isEncrypted: map['isEncrypted'] ?? false,
    isHidden: map['isHidden'] ?? false,
  );
}