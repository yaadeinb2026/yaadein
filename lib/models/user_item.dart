enum UserItemCategory {
  lostAndFound('lostAndFound', 'Lost & Found'),
  health('health', 'Health');

  const UserItemCategory(this.id, this.label);

  final String id;
  final String label;
}

class UserItem {
  const UserItem({required this.id, required this.item});

  final String id;
  final String item;

  factory UserItem.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    return UserItem(id: id, item: data['item'] as String? ?? '');
  }
}
