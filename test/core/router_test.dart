import 'package:collab_playlist/core/router/app_router.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/preferences/domain/music_platform.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('appRedirect', () {
    const user = AppUser(uid: 'u1', name: 'Ana');

    test('sem preferencia -> escolha de plataforma', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncData<MusicPlatform?>(null),
          location: '/',
        ),
        '/choose-platform',
      );
    });

    test('sem preferencia preserva convite durante escolha', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncData<MusicPlatform?>(null),
          location: '/join/ABC123',
        ),
        '/choose-platform?redirect=%2Fjoin%2FABC123',
      );
    });

    test('sem preferencia preserva convite vindo da splash', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncData<MusicPlatform?>(null),
          location: '/splash?redirect=%2Fjoin%2FABC123',
        ),
        '/choose-platform?redirect=%2Fjoin%2FABC123',
      );
    });

    test('com preferencia na escolha -> segue para home', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncData<MusicPlatform?>(
            MusicPlatform.spotify,
          ),
          location: '/choose-platform',
        ),
        '/',
      );
    });

    test('com preferencia retoma convite apos escolha', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncData<MusicPlatform?>(
            MusicPlatform.spotify,
          ),
          location: '/choose-platform?redirect=%2Fjoin%2FABC123',
        ),
        '/join/ABC123',
      );
    });

    test('deslogado retoma convite no login apos escolha', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(null),
          preferredPlatform: const AsyncData<MusicPlatform?>(
            MusicPlatform.spotify,
          ),
          location: '/choose-platform?redirect=%2Fjoin%2FABC123',
        ),
        '/login?redirect=%2Fjoin%2FABC123',
      );
    });

    test('preferencia carregando -> splash', () {
      expect(
        appRedirect(
          authState: const AsyncData<AppUser?>(user),
          preferredPlatform: const AsyncLoading<MusicPlatform?>(),
          location: '/',
        ),
        '/splash',
      );
    });
  });

  group('authRedirect', () {
    const user = AppUser(uid: 'u1', name: 'Ana');

    test('deslogado em rota protegida -> /login', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(null),
        location: '/',
      );
      expect(target, '/login');
    });

    test('deslogado em convite preserva destino no login', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(null),
        location: '/join/ABC123',
      );
      expect(target, '/login?redirect=%2Fjoin%2FABC123');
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

    test('logado apos login volta ao convite preservado', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(user),
        location: '/login?redirect=%2Fjoin%2FABC123',
      );
      expect(target, '/join/ABC123');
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
      expect(target, '/splash?redirect=%2F');
    });

    test('carregando convite preserva destino na splash', () {
      final target = authRedirect(
        authState: const AsyncLoading<AppUser?>(),
        location: '/join/ABC123',
      );
      expect(target, '/splash?redirect=%2Fjoin%2FABC123');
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

    test('logado na splash volta ao convite preservado', () {
      final target = authRedirect(
        authState: const AsyncData<AppUser?>(user),
        location: '/splash?redirect=%2Fjoin%2FABC123',
      );
      expect(target, '/join/ABC123');
    });
  });
}
