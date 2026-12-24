import 'package:cloud_firestore/cloud_firestore.dart';

enum UserItemCategory {
  lostAndFound('lostAndFound', 'Lost & Found'),
  health('health', 'Health');

  const UserItemCategory(this.id, this.label);

  final String id;
  final String label;
}

class UserItem {
  const UserItem({
    required this.id,
    this.item = '',
    this.description = '',
    this.locationDetails = '',
    this.reminderAt,
    this.reminderFrequency = '',
    this.symptomDetail = '',
    this.age,
    this.patient = '',
    this.medicine = '',
    this.quantity,
    this.recommendedBy = '',
  });

  final String id;
  final String item;
  final String description;
  final String locationDetails;
  final DateTime? reminderAt;
  final String reminderFrequency;
  final String symptomDetail;
  final int? age;
  final String patient;
  final String medicine;
  final num? quantity;
  final String recommendedBy;

  factory UserItem.fromMap({
    required String id,
    required Map<String, dynamic> data,
  }) {
    final reminderAt = data['reminderAt'];
    return UserItem(
      id: id,
      item: data['item'] as String? ?? '',
      description: data['description'] as String? ?? '',
      locationDetails: data['locationDetails'] as String? ?? '',
      reminderAt: reminderAt is Timestamp
          ? reminderAt.toDate()
          : reminderAt is DateTime
              ? reminderAt
              : null,
      reminderFrequency: data['reminderFrequency'] as String? ?? '',
      symptomDetail: data['symptomDetail'] as String? ?? '',
      age: (data['age'] as num?)?.toInt(),
      patient: data['patient'] as String? ?? '',
      medicine: data['medicine'] as String? ?? '',
      quantity: data['quantity'] as num?,
      recommendedBy: data['recommendedBy'] as String? ?? '',
    );
  }
}
