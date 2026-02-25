import 'package:firebase_auth/firebase_auth.dart';
import '../../domain/entities/user_entity.dart';

/// Data model for User — handles serialization between Firebase / API / local DB.
class UserModel {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool biometricEnabled;
  final bool pinEnabled;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    required this.createdAt,
  });

  /// Create model from Firebase Auth User object.
  factory UserModel.fromFirebaseUser(User user) {
    return UserModel(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
      photoUrl: user.photoURL,
      createdAt: user.metadata.creationTime ?? DateTime.now(),
    );
  }

  /// Create model from backend API JSON response.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      displayName: json['display_name'] as String?,
      photoUrl: json['photo_url'] as String?,
      biometricEnabled: json['biometric_enabled'] as bool? ?? false,
      pinEnabled: json['pin_enabled'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'display_name': displayName,
    'photo_url': photoUrl,
    'biometric_enabled': biometricEnabled,
    'pin_enabled': pinEnabled,
    'created_at': createdAt.toIso8601String(),
  };

  UserEntity toEntity() => UserEntity(
    id: id,
    email: email,
    displayName: displayName,
    photoUrl: photoUrl,
    biometricEnabled: biometricEnabled,
    pinEnabled: pinEnabled,
    createdAt: createdAt,
  );
}
