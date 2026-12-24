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
    items.sort((left, right) => _primaryValue(left, category)
        .toLowerCase()
        .compareTo(_primaryValue(right, category).toLowerCase()));
    return items;
  }

  String _primaryValue(UserItem item, UserItemCategory category) =>
      category == UserItemCategory.health && item.symptomDetail.isNotEmpty
          ? item.symptomDetail
          : item.item;

  Future<UserItem> saveItem({
    required String uid,
    required UserItemCategory category,
    required String item,
    String? itemId,
    String description = '',
    String locationDetails = '',
    DateTime? reminderAt,
    String reminderFrequency = '',
    String symptomDetail = '',
    int? age,
    String patient = '',
    String medicine = '',
    num? quantity,
    String recommendedBy = '',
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
        'description': description.trim(),
        'locationDetails': locationDetails.trim(),
        'reminderAt': reminderAt == null ? null : Timestamp.fromDate(reminderAt),
        'reminderFrequency': reminderFrequency,
        'symptomDetail': symptomDetail.trim(),
        'age': age,
        'patient': patient.trim(),
        'medicine': medicine.trim(),
        'quantity': quantity,
        'recommendedBy': recommendedBy.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (itemId == null) 'createdAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    return UserItem(
      id: reference.id,
      item: value,
      description: description.trim(),
      locationDetails: locationDetails.trim(),
      reminderAt: reminderAt,
      reminderFrequency: reminderFrequency,
      symptomDetail: symptomDetail.trim(),
      age: age,
      patient: patient.trim(),
      medicine: medicine.trim(),
      quantity: quantity,
      recommendedBy: recommendedBy.trim(),
    );
  }
}

