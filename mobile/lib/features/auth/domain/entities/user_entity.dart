import 'package:equatable/equatable.dart';

/// Core user entity — minimal data stored locally.
/// No PII beyond what Firebase Auth provides.
class UserEntity extends Equatable {
  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final bool biometricEnabled;
  final bool pinEnabled;
  final DateTime createdAt;

  const UserEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.biometricEnabled = false,
    this.pinEnabled = false,
    required this.createdAt,
  });

  UserEntity copyWith({
    bool? biometricEnabled,
    bool? pinEnabled,
    String? displayName,
    String? photoUrl,
  }) {
    return UserEntity(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      pinEnabled: pinEnabled ?? this.pinEnabled,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    email,
    displayName,
    photoUrl,
    biometricEnabled,
    pinEnabled,
    createdAt,
  ];
}
