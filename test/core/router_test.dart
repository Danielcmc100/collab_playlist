import 'package:collab_playlist/core/router/app_router.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('authRedirect', () {
    const user = AppUser(uid: 'u1', name: 'Ana');

    test('deslogado em rota protegida -> /login', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(null),
        location: '/',
      );
      expect(target, '/login');
    });

    test('deslogado ja em /login -> sem redirect', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(null),
        location: '/login',
      );
      expect(target, isNull);
    });

    test('logado em /login -> /', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(user),
        location: '/login',
      );
      expect(target, '/');
    });

    test('logado em rota protegida -> sem redirect (sessao persistida)', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(user),
        location: '/playlist/42',
      );
      expect(target, isNull);
    });

    test('carregando fora da splash -> /splash', () {
      final target = authRedirect(
        authState: const AsyncLoading<AppUser?>(),
        location: '/',
      );
      expect(target, '/splash');
    });

    test('carregando ja na splash -> sem redirect', () {
      final target = authRedirect(
        authState: const AsyncLoading<AppUser?>(),
        location: '/splash',
      );
      expect(target, isNull);
    });

    test('logado na splash -> /', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(user),
        location: '/splash',
      );
      expect(target, '/');
    });
  });
}
