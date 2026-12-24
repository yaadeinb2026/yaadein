class UserModel {
  final String id;
  final String phoneNumber;
  final DateTime loginTime;

  UserModel({
    required this.id,
    required this.phoneNumber,
    required this.loginTime,
  });

  String get fullPhoneNumber => phoneNumber;
}
