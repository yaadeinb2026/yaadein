import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../models/user_profile.dart';
import '../services/otp_auth_service.dart';
import '../services/user_profile_service.dart';

import 'package:image_picker/image_picker.dart';

enum AuthStatus {
  unauthenticated,
  sendingOtp,
  otpSent,
  resendingOtp,
  verifyingOtp,
  loadingProfile,
  profileRequired,
  savingProfile,
  editingProfile,
  updatingProfile,
  profileLoadFailed,
  authenticated,
}

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    OtpAuthService? authService,
    UserProfileService? profileService,
  }) : _authService = authService ?? OtpAuthService(),
       _profileService = profileService ?? UserProfileService() {
    _user = _authService.currentUser;
    if (_user != null) {
      _status = AuthStatus.loadingProfile;
      _resolveAuthenticatedUser(_user!);
    }
    _authSubscription = _authService.authStateChanges.listen(_handleAuthChange);
  }

  final OtpAuthService _authService;
  final UserProfileService _profileService;
  StreamSubscription<UserModel?>? _authSubscription;

  AuthStatus _status = AuthStatus.unauthenticated;
  UserModel? _user;
  UserProfile? _profile;
  String? _phoneNumber;
  static const _countryCode = '+91';
  String? _errorMessage;
  // Timer for resending OTP
  int _resendCountdown = 30;
  Timer? _resendTimer;
  String? _resolvingProfileUid;
  String? _resolvedProfileUid;
  Future<void>? _profileResolution;
  int _profileLoadGeneration = 0;

  AuthStatus get status => _status;
  UserModel? get user => _user;
  UserProfile? get profile => _profile;
  String? get phoneNumber => _phoneNumber;
  String get countryCode => _countryCode;
  String? get errorMessage => _errorMessage;
  int get resendCountdown => _resendCountdown;
  bool get canResendOtp => _resendCountdown == 0;

  /// Send OTP to the provided phone number
  Future<bool> sendOtp(String phone) async {
    _phoneNumber = phone;
    _status = AuthStatus.sendingOtp;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendOtp(
        phone,
        _countryCode,
        onAutoVerified: _handleAuthChange,
      );
      if (_user == null) {
        _status = AuthStatus.otpSent;
        _startResendTimer();
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = _errorText(e);
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return false;
    }
  }

  /// Verify entered OTP code
  Future<bool> verifyOtp(String otp) async {
    _status = AuthStatus.verifyingOtp;
    _errorMessage = null;
    notifyListeners();

    try {
      final verifiedUser = await _authService.verifyOtp(otp);
      await _resolveAuthenticatedUser(verifiedUser);
      _resendTimer?.cancel();
      return true;
    } catch (e) {
      _errorMessage = _errorText(e);
      _status = AuthStatus.otpSent;
      notifyListeners();
      return false;
    }
  }

  Future<bool> saveProfile(
    UserProfile profile, {
    XFile? photo,
    bool removePhoto = false,
  }) async {
    final isEditing = _status == AuthStatus.editingProfile;
    final failureStatus = isEditing
        ? AuthStatus.editingProfile
        : AuthStatus.profileRequired;
    final user = _user;
    if (user == null) {
      _errorMessage = 'Sign in before saving a profile.';
      _status = failureStatus;
      notifyListeners();
      return false;
    }
    if (profile.mobileNumber.trim().isEmpty) {
      _errorMessage = 'A verified mobile number is required.';
      _status = failureStatus;
      notifyListeners();
      return false;
    }
    if (profile.uid != user.id || profile.mobileNumber != user.phoneNumber) {
      _errorMessage = 'The profile must use the verified phone number.';
      _status = failureStatus;
      notifyListeners();
      return false;
    }
    if (profile.name.trim().isEmpty) {
      _errorMessage = 'Name is required.';
      _status = failureStatus;
      notifyListeners();
      return false;
    }

    _status = isEditing
        ? AuthStatus.updatingProfile
        : AuthStatus.savingProfile;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _profileService.saveProfile(
        profile,
        photo: photo,
        removePhoto: removePhoto,
      );
      _resolvedProfileUid = user.id;
      _status = AuthStatus.authenticated;
      notifyListeners();
      return true;
    } catch (error) {
      _errorMessage = _errorText(error);
      _status = failureStatus;
      notifyListeners();
      return false;
    }
  }

  void beginProfileEdit() {
    if (_status != AuthStatus.authenticated || _profile == null) return;
    _errorMessage = null;
    _status = AuthStatus.editingProfile;
    notifyListeners();
  }

  void cancelProfileEdit() {
    if (_status == AuthStatus.editingProfile) {
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> retryProfileLoad() async {
    final user = _user;
    if (user != null) await _resolveAuthenticatedUser(user, force: true);
  }

  /// Resend OTP code
  Future<bool> resendOtp() async {
    if (!canResendOtp || _phoneNumber == null) return false;

    _status = AuthStatus.resendingOtp;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.sendOtp(
        _phoneNumber!,
        _countryCode,
        onAutoVerified: _handleAuthChange,
      );
      if (_user == null) {
        _status = AuthStatus.otpSent;
        _startResendTimer();
        notifyListeners();
      }
      return true;
    } catch (e) {
      _errorMessage = _errorText(e);
      _status = AuthStatus.otpSent;
      notifyListeners();
      return false;
    }
  }

  /// Reset to phone input screen
  void resetToPhoneInput() {
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    _resendTimer?.cancel();
    notifyListeners();
  }

  /// Logout active user session
  Future<void> logout() async {
    await _authService.signOut();
    _profileLoadGeneration++;
    _profileResolution = null;
    _resolvingProfileUid = null;
    _user = null;
    _profile = null;
    _resolvedProfileUid = null;
    _status = AuthStatus.unauthenticated;
    _phoneNumber = null;
    _errorMessage = null;
    _resendTimer?.cancel();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _resendCountdown = 30;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCountdown > 0) {
        _resendCountdown--;
        notifyListeners();
      } else {
        timer.cancel();
      }
    });
  }

  void _handleAuthChange(UserModel? user) {
    if (user != null) {
      _resolveAuthenticatedUser(user);
      return;
    }
    if (_user != null) {
      _user = null;
      _profile = null;
      _resolvedProfileUid = null;
      _resolvingProfileUid = null;
      _profileResolution = null;
      _profileLoadGeneration++;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
    }
  }

  Future<void> _resolveAuthenticatedUser(UserModel user, {bool force = false}) {
    _user = user;
    if (!force && _resolvedProfileUid == user.id) return Future.value();
    if (!force && _resolvingProfileUid == user.id) {
      return _profileResolution ?? Future.value();
    }
    _resolvingProfileUid = user.id;
    _status = AuthStatus.loadingProfile;
    _errorMessage = null;
    notifyListeners();
    final generation = ++_profileLoadGeneration;
    final resolution = _loadProfile(user, generation);
    _profileResolution = resolution;
    return resolution;
  }

  Future<void> _loadProfile(UserModel user, int generation) async {
    try {
      final loadedProfile = await _profileService.loadProfile(
        uid: user.id,
        verifiedMobileNumber: user.phoneNumber,
      );
      if (generation != _profileLoadGeneration || _user?.id != user.id) return;
      _profile = loadedProfile;
      _resolvedProfileUid = user.id;
      _status = loadedProfile == null || !loadedProfile.isComplete
          ? AuthStatus.profileRequired
          : AuthStatus.authenticated;
    } catch (error) {
      if (generation != _profileLoadGeneration || _user?.id != user.id) return;
      _errorMessage = _errorText(error);
      _status = AuthStatus.profileLoadFailed;
    } finally {
      if (generation == _profileLoadGeneration &&
          _resolvingProfileUid == user.id) {
        _resolvingProfileUid = null;
        _profileResolution = null;
      }
      notifyListeners();
    }
  }

  String _errorText(Object error) {
    if (error is FirebaseAuthException) {
      return error.message ?? 'Phone verification failed (${error.code}).';
    }
    return error.toString().replaceAll('Exception: ', '');
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }
}
