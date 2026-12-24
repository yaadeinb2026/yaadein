class UserProfile {
  const UserProfile({
    required this.uid,
    required this.mobileNumber,
    required this.name,
    this.flat = '',
    this.society = '',
    this.state = '',
    this.country = '',
    this.pincode = '',
    this.dateOfBirth,
    this.gender,
    this.photoUrl,
    this.email,
  });

  final String uid;
  final String mobileNumber;
  final String name;
  final String flat;
  final String society;
  final String state;
  final String country;
  final String pincode;
  final DateTime? dateOfBirth;
  final String? gender;
  final String? photoUrl;
  final String? email;

  bool get isComplete =>
      name.trim().isNotEmpty && mobileNumber.trim().isNotEmpty;

  Map<String, Object?> toMap() => {
    'name': name.trim(),
    'mobileNumber': mobileNumber.trim(),
    'flat': flat.trim(),
    'society': society.trim(),
    'state': state.trim(),
    'country': country.trim(),
    'pincode': pincode.trim(),
    'dateOfBirth': dateOfBirth?.toIso8601String(),
    'gender': gender,
    'photoUrl': photoUrl,
    'email': email?.trim(),
  };

  factory UserProfile.fromMap({
    required String uid,
    required String verifiedMobileNumber,
    required Map<String, dynamic> data,
  }) {
    final dateValue = data['dateOfBirth'];
    return UserProfile(
      uid: uid,
      mobileNumber: (data['mobileNumber'] as String?)?.trim().isNotEmpty == true
          ? (data['mobileNumber'] as String).trim()
          : verifiedMobileNumber,
      name: data['name'] as String? ?? '',
      flat: data['flat'] as String? ?? '',
      society: data['society'] as String? ?? '',
      state: data['state'] as String? ?? '',
      country: data['country'] as String? ?? '',
      pincode: data['pincode'] as String? ?? '',
      dateOfBirth: dateValue is String ? DateTime.tryParse(dateValue) : null,
      gender: data['gender'] as String?,
      photoUrl: data['photoUrl'] as String?,
      email: data['email'] as String?,
    );
  }
}
