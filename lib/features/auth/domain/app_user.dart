import 'package:firebase_auth/firebase_auth.dart';

/// Usuario autenticado da aplicacao.
///
/// Modelo imutavel desacoplado do firebase_auth. Use
/// [AppUser.fromFirebaseUser] para mapear um [User] do firebase.
class AppUser {
  const AppUser({
    required this.uid,
    this.name,
    this.photoUrl,
    this.email,
  });

  /// Mapeia um [User] do firebase_auth para um [AppUser].
  factory AppUser.fromFirebaseUser(User user) {
    return AppUser(
      uid: user.uid,
      name: user.displayName,
      photoUrl: user.photoURL,
      email: user.email,
    );
  }

  final String uid;
  final String? name;
  final String? photoUrl;
  final String? email;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppUser &&
        other.uid == uid &&
        other.name == name &&
        other.photoUrl == photoUrl &&
        other.email == email;
  }

  @override
  int get hashCode => Object.hash(uid, name, photoUrl, email);

  @override
  String toString() =>
      'AppUser(uid: $uid, name: $name, email: $email, photoUrl: $photoUrl)';
}
