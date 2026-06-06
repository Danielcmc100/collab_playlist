import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository.dart';
import '../domain/app_user.dart';

/// Provider do repositorio de autenticacao.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

/// Estado de autenticacao atual como [AsyncValue<AppUser?>].
///
/// Loading enquanto o Firebase restaura a sessao; data(null) quando deslogado;
/// data(AppUser) quando logado.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});
