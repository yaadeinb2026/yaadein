import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:yaadein/models/user_model.dart';
import 'package:yaadein/models/user_profile.dart';
import 'package:yaadein/providers/auth_provider.dart';
import 'package:yaadein/services/otp_auth_service.dart';
import 'package:yaadein/services/user_profile_service.dart';

void main() {
  group('AuthProvider Tests', () {
    late AuthProvider authProvider;
    late FakeOtpAuthService authService;
    late FakeUserProfileService profileService;

    setUp(() {
      authService = FakeOtpAuthService();
      profileService = FakeUserProfileService();
      authProvider = AuthProvider(
        authService: authService,
        profileService: profileService,
      );
    });

    tearDown(() {
      authProvider.dispose();
      authService.dispose();
    });

    test('Initial state should be unauthenticated', () {
      expect(authProvider.status, AuthStatus.unauthenticated);
      expect(authProvider.user, isNull);
      expect(authProvider.countryCode, '+91');
    });

    test('sendOtp success updates status to otpSent', () async {
      final success = await authProvider.sendOtp('0000000000');
      expect(success, isTrue);
      expect(authProvider.status, AuthStatus.otpSent);
      expect(authProvider.phoneNumber, '0000000000');
      expect(authService.requestedNumber, '+910000000000');
    });

    test('first verified login requires profile setup', () async {
      await authProvider.sendOtp('0000000000');
      final verified = await authProvider.verifyOtp('654321');
      expect(verified, isTrue);
      expect(authProvider.status, AuthStatus.profileRequired);
      expect(authProvider.user, isNotNull);
      expect(authProvider.user?.phoneNumber, '+910000000000');
    });

    test('profile save completes setup and stores profile data', () async {
      await authProvider.sendOtp('0000000000');
      await authProvider.verifyOtp('654321');
      final user = authProvider.user!;

      await authProvider.saveProfile(
        UserProfile(
          uid: user.id,
          mobileNumber: user.phoneNumber,
          name: 'Asha Sharma',
          flat: '12B',
          society: 'Green Homes',
          state: 'Maharashtra',
          country: 'India',
          pincode: '400001',
          email: 'asha@example.com',
        ),
      );

      expect(authProvider.status, AuthStatus.authenticated);
      expect(authProvider.profile?.name, 'Asha Sharma');
      expect(profileService.savedProfile?.mobileNumber, '+910000000000');
      expect(profileService.savedProfile?.pincode, '400001');
    });

    test('editing saves profile fields without changing verified mobile', () async {
      await authProvider.sendOtp('0000000000');
      await authProvider.verifyOtp('654321');
      final user = authProvider.user!;
      await authProvider.saveProfile(
        UserProfile(
          uid: user.id,
          mobileNumber: user.phoneNumber,
          name: 'Before Edit',
        ),
      );

      authProvider.beginProfileEdit();
      expect(authProvider.status, AuthStatus.editingProfile);
      final changedPhone = await authProvider.saveProfile(
        UserProfile(
          uid: user.id,
          mobileNumber: '+919999999999',
          name: 'After Edit',
        ),
      );
      expect(changedPhone, isFalse);
      expect(authProvider.status, AuthStatus.editingProfile);
      expect(profileService.savedProfile?.mobileNumber, user.phoneNumber);

      final saved = await authProvider.saveProfile(
        UserProfile(
          uid: user.id,
          mobileNumber: user.phoneNumber,
          name: 'After Edit',
          flat: '22A',
          society: 'New Society',
        ),
      );
      expect(saved, isTrue);
      expect(authProvider.status, AuthStatus.authenticated);
      expect(authProvider.profile?.name, 'After Edit');
      expect(authProvider.profile?.flat, '22A');
      expect(authProvider.profile?.mobileNumber, user.phoneNumber);
    });

    test('profile photo can be explicitly removed', () async {
      await authProvider.sendOtp('0000000000');
      await authProvider.verifyOtp('654321');
      final user = authProvider.user!;
      await authProvider.saveProfile(
        UserProfile(
          uid: user.id,
          mobileNumber: user.phoneNumber,
          name: 'Photo User',
          photoUrl: 'https://example.test/old-photo.jpg',
        ),
      );

      authProvider.beginProfileEdit();
      final saved = await authProvider.saveProfile(
        authProvider.profile!,
        removePhoto: true,
      );

      expect(saved, isTrue);
      expect(profileService.lastRemovePhoto, isTrue);
      expect(authProvider.profile?.photoUrl, isNull);
    });

    test('existing profile is restored on a later auth event', () async {
      profileService.savedProfile = const UserProfile(
        uid: 'firebase-test-uid',
        mobileNumber: '+919876543210',
        name: 'Returning User',
      );
      authService.emitUser(
        UserModel(
          id: 'firebase-test-uid',
          phoneNumber: '+919876543210',
          loginTime: DateTime(2026),
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(authProvider.status, AuthStatus.authenticated);
      expect(authProvider.profile?.name, 'Returning User');
    });

    test('profile read failures are recoverable and do not look like new users', () async {
      profileService.failLoad = true;
      authService.emitUser(
        UserModel(
          id: 'firebase-test-uid',
          phoneNumber: '+919876543210',
          loginTime: DateTime(2026),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(authProvider.status, AuthStatus.profileLoadFailed);

      profileService.failLoad = false;
      await authProvider.retryProfileLoad();
      expect(authProvider.status, AuthStatus.profileRequired);
    });

    test('profile name is mandatory before saving', () async {
      await authProvider.sendOtp('0000000000');
      await authProvider.verifyOtp('654321');
      final user = authProvider.user!;

      await authProvider.saveProfile(
        UserProfile(uid: user.id, mobileNumber: user.phoneNumber, name: ' '),
      );

      expect(authProvider.status, AuthStatus.profileRequired);
      expect(authProvider.errorMessage, 'Name is required.');
      expect(profileService.savedProfile, isNull);
    });

    test('verifyOtp with wrong code fails and sets errorMessage', () async {
      await authProvider.sendOtp('0000000000');
      final verified = await authProvider.verifyOtp('000000');
      expect(verified, isFalse);
      expect(authProvider.status, AuthStatus.otpSent);
      expect(authProvider.user, isNull);
      expect(authProvider.errorMessage, contains('Invalid verification code'));
    });

    test('logout resets auth state', () async {
      await authProvider.sendOtp('0000000000');
      await authProvider.verifyOtp('654321');
      expect(authProvider.status, AuthStatus.profileRequired);

      await authProvider.logout();
      expect(authProvider.status, AuthStatus.unauthenticated);
      expect(authProvider.user, isNull);
    });
  });
}

class FakeOtpAuthService extends OtpAuthService {
  final _authChanges = StreamController<UserModel?>.broadcast(sync: true);
  UserModel? _user;
  String? requestedNumber;

  void emitUser(UserModel? user) {
    _user = user;
    _authChanges.add(user);
  }

  @override
  UserModel? get currentUser => _user;

  @override
  Stream<UserModel?> get authStateChanges => _authChanges.stream;

  @override
  Future<void> sendOtp(
    String phoneNumber,
    String countryCode, {
    required void Function(UserModel user) onAutoVerified,
  }) async {
    requestedNumber = '$countryCode$phoneNumber';
  }

  @override
  Future<UserModel> verifyOtp(String smsCode) async {
    if (smsCode != '654321') {
      throw Exception('Invalid verification code');
    }
    _user = UserModel(
      id: 'firebase-test-uid',
      phoneNumber: requestedNumber!,
      loginTime: DateTime(2026),
    );
    _authChanges.add(_user);
    return _user!;
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _authChanges.add(null);
  }

  Future<void> dispose() => _authChanges.close();
}

class FakeUserProfileService extends UserProfileService {
  UserProfile? savedProfile;
  bool failLoad = false;
  bool lastRemovePhoto = false;

  @override
  Future<UserProfile?> loadProfile({
    required String uid,
    required String verifiedMobileNumber,
  }) async {
    if (failLoad) throw Exception('Profile service unavailable');
    return savedProfile?.uid == uid ? savedProfile : null;
  }

  @override
  Future<UserProfile> saveProfile(
    UserProfile profile, {
    XFile? photo,
    bool removePhoto = false,
  }) async {
    lastRemovePhoto = removePhoto;
    savedProfile = removePhoto
        ? UserProfile(
            uid: profile.uid,
            mobileNumber: profile.mobileNumber,
            name: profile.name,
            flat: profile.flat,
            society: profile.society,
            state: profile.state,
            country: profile.country,
            pincode: profile.pincode,
            dateOfBirth: profile.dateOfBirth,
            gender: profile.gender,
            email: profile.email,
          )
        : profile;
    return savedProfile!;
  }
}
