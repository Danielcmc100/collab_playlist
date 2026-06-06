import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/app_user.dart';

/// Repositorio de autenticacao via Firebase Auth + Google Sign-In.
///
/// O fluxo real do Google fica isolado atras do split [kIsWeb] e nao e
/// coberto por testes unitarios; apenas o mapeamento do stream e o signOut
/// sao testados.
class AuthRepository {
  AuthRepository({FirebaseAuth? firebaseAuth})
      : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _firebaseAuth;

  /// Emite o usuario autenticado (ou null) sempre que o estado muda.
  Stream<AppUser?> authStateChanges() {
    return _firebaseAuth.authStateChanges().map(
          (user) => user == null ? null : AppUser.fromFirebaseUser(user),
        );
  }

  /// Inicia o fluxo de login com o Google.
  ///
  /// Na web usa o popup nativo do Firebase; no Android usa o fluxo do
  /// google_sign_in 7.x e troca o idToken por uma credencial do Firebase.
  Future<void> signInWithGoogle() async {
    if (kIsWeb) {
      await _firebaseAuth.signInWithPopup(GoogleAuthProvider());
      return;
    }

    final signIn = GoogleSignIn.instance;
    await signIn.initialize();
    final account = await signIn.authenticate();
    final idToken = account.authentication.idToken;
    final credential = GoogleAuthProvider.credential(idToken: idToken);
    await _firebaseAuth.signInWithCredential(credential);
  }

  /// Encerra a sessao no Firebase e, no Android, tambem no Google Sign-In.
  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    if (!kIsWeb) {
      await GoogleSignIn.instance.signOut();
    }
  }
}
