import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_profile.dart';

class UserProfileService {
  UserProfileService({FirebaseFirestore? firestore, FirebaseStorage? storage})
    : _firestoreInstance = firestore,
      _storageInstance = storage;

  FirebaseFirestore? _firestoreInstance;
  FirebaseStorage? _storageInstance;

  FirebaseFirestore get _firestore =>
      _firestoreInstance ??= FirebaseFirestore.instance;
  FirebaseStorage get _storage => _storageInstance ??= FirebaseStorage.instance;

  Future<UserProfile?> loadProfile({
    required String uid,
    required String verifiedMobileNumber,
  }) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserProfile.fromMap(
      uid: uid,
      verifiedMobileNumber: verifiedMobileNumber,
      data: data,
    );
  }

  Future<UserProfile> saveProfile(
    UserProfile profile, {
    XFile? photo,
    bool removePhoto = false,
  }) async {
    var profileToSave = profile;
    Reference? newPhotoReference;
    if (photo != null) {
      final bytes = await photo.readAsBytes();
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        throw StateError('Choose a profile photo smaller than 5 MB.');
      }
      final extension = _imageExtension(photo.name, photo.mimeType);
      final contentType = _mimeType(extension);
      final reference = _storage.ref().child(
        'profiles/${profile.uid}/avatar_${DateTime.now().microsecondsSinceEpoch}.$extension',
      );
      await reference.putData(
        bytes,
        SettableMetadata(contentType: contentType),
      );
      newPhotoReference = reference;
      profileToSave = UserProfile(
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
        photoUrl: await reference.getDownloadURL(),
        email: profile.email,
      );
    } else if (removePhoto) {
      profileToSave = UserProfile(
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
        photoUrl: null,
        email: profile.email,
      );
    }

    await _firestore.collection('users').doc(profile.uid).set({
      ...profileToSave.toMap(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    if (profile.photoUrl != null && (photo != null || removePhoto)) {
      try {
        final oldReference = _storage.refFromURL(profile.photoUrl!);
        if (newPhotoReference == null ||
            oldReference.fullPath != newPhotoReference.fullPath) {
          await oldReference.delete();
        }
      } catch (_) {
        // The profile is already saved; an orphaned old image is non-fatal.
      }
    }
    return profileToSave;
  }

  String _imageExtension(String fileName, String? mimeType) {
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    if (const {'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      return extension;
    }
    return switch (mimeType) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
  }

  String _mimeType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };
}
