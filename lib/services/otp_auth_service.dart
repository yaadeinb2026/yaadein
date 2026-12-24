import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../models/user_model.dart';

class OtpAuthService {
  OtpAuthService({FirebaseAuth? auth}) : _authInstance = auth;

  FirebaseAuth? _authInstance;
  FirebaseAuth get _auth => _authInstance ??= FirebaseAuth.instance;

  String? _verificationId;
  int? _resendToken;
  ConfirmationResult? _webConfirmationResult;

  UserModel? get currentUser => _toUserModel(_auth.currentUser);

  Stream<UserModel?> get authStateChanges =>
      _auth.authStateChanges().map(_toUserModel);

  /// Requests an SMS verification code for the supplied international number.
  Future<void> sendOtp(
    String phoneNumber,
    String countryCode, {
    required void Function(UserModel user) onAutoVerified,
  }) async {
    final fullNumber = '$countryCode$phoneNumber';

    // Web phone auth (including localhost) uses signInWithPhoneNumber and its
    // ConfirmationResult; verifyPhoneNumber is for native Android/iOS flows.
    if (kIsWeb) {
      _webConfirmationResult = await _auth.signInWithPhoneNumber(fullNumber);
      return;
    }

    final codeSent = Completer<void>();
    await _auth.verifyPhoneNumber(
      phoneNumber: fullNumber,
      forceResendingToken: _resendToken,
      verificationCompleted: (credential) async {
        try {
          final result = await _auth.signInWithCredential(credential);
          final user = _toUserModel(result.user);
          if (user != null) onAutoVerified(user);
          if (!codeSent.isCompleted) codeSent.complete();
        } catch (error, stackTrace) {
          if (!codeSent.isCompleted) codeSent.completeError(error, stackTrace);
        }
      },
      verificationFailed: (error) {
        if (!codeSent.isCompleted) codeSent.completeError(error);
      },
      codeSent: (verificationId, resendToken) {
        _verificationId = verificationId;
        _resendToken = resendToken;
        if (!codeSent.isCompleted) codeSent.complete();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _verificationId = verificationId;
      },
    );
    await codeSent.future;
  }

  /// Signs in with the code the user received from Firebase by SMS.
  Future<UserModel> verifyOtp(String smsCode) async {
    final UserCredential result;
    if (kIsWeb) {
      final confirmation = _webConfirmationResult;
      if (confirmation == null) {
        throw FirebaseAuthException(
          code: 'missing-verification',
          message: 'Request a verification code before entering it.',
        );
      }
      result = await confirmation.confirm(smsCode);
      _webConfirmationResult = null;
    } else {
      final verificationId = _verificationId;
      if (verificationId == null) {
        throw FirebaseAuthException(
          code: 'missing-verification',
          message: 'Request a verification code before entering it.',
        );
      }
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: smsCode,
      );
      result = await _auth.signInWithCredential(credential);
      _verificationId = null;
    }

    final user = _toUserModel(result.user);
    if (user == null) {
      throw FirebaseAuthException(
        code: 'missing-user',
        message: 'Firebase did not return an authenticated user.',
      );
    }
    return user;
  }

  Future<void> signOut() => _auth.signOut();

  static UserModel? _toUserModel(User? user) {
    if (user == null) return null;
    return UserModel(
      id: user.uid,
      phoneNumber: user.phoneNumber ?? '',
      loginTime: DateTime.now(),
    );
  }
}
