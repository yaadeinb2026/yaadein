import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_item.dart';

class UserItemService {
  UserItemService({FirebaseFirestore? firestore}) : _firestoreInstance = firestore;

  FirebaseFirestore? _firestoreInstance;

  FirebaseFirestore get _firestore =>
      _firestoreInstance ??= FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _items(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('items');

  Future<List<UserItem>> loadItems({
    required String uid,
    required UserItemCategory category,
  }) async {
    final snapshot = await _items(uid)
        .where('category', isEqualTo: category.id)
        .get();
    final items = snapshot.docs
        .map((document) => UserItem.fromMap(id: document.id, data: document.data()))
        .toList();
    items.sort((left, right) => left.item.toLowerCase().compareTo(right.item.toLowerCase()));
    return items;
  }

  Future<UserItem> saveItem({
    required String uid,
    required UserItemCategory category,
    required String item,
    String? itemId,
  }) async {
    final value = item.trim();
    if (value.isEmpty) throw ArgumentError('Item cannot be empty.');

    final reference = itemId == null
        ? _items(uid).doc()
        : _items(uid).doc(itemId);
    await reference.set(
      {
        'item': value,
        'category': category.id,
        'updatedAt': FieldValue.serverTimestamp(),
        if (itemId == null) 'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    return UserItem(id: reference.id, item: value);
  }
}

