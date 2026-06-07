import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/playlists/application/playlist_providers.dart';
import 'package:collab_playlist/features/playlists/data/playlist_repository.dart';
import 'package:collab_playlist/features/playlists/presentation/join_playlist_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements PlaylistRepository {}

void main() {
  const user = AppUser(uid: 'u1', name: 'Ana');

  setUpAll(() {
    registerFallbackValue(user);
  });

  Widget buildSubject(PlaylistRepository repository) {
    final router = GoRouter(
      initialLocation: '/join/ABC123',
      routes: [
        GoRoute(
          path: '/join/:code',
          builder: (context, state) =>
              JoinPlaylistScreen(code: state.pathParameters['code']!),
        ),
        GoRoute(
          path: '/playlist/:id',
          builder: (context, state) =>
              Text('playlist:${state.pathParameters['id']}'),
        ),
        GoRoute(path: '/', builder: (context, state) => const Text('home')),
      ],
    );

    return ProviderScope(
      overrides: [
        playlistRepositoryProvider.overrideWithValue(repository),
        authStateProvider.overrideWith((ref) => Stream.value(user)),
      ],
      child: MaterialApp.router(routerConfig: router),
    );
  }

  testWidgets('entra pelo codigo do link e abre a playlist', (tester) async {
    final repository = _MockRepository();
    when(
      () => repository.joinByCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    ).thenAnswer((_) async => 'pl1');

    await tester.pumpWidget(buildSubject(repository));
    await tester.pumpAndSettle();

    expect(find.text('playlist:pl1'), findsOneWidget);
    verify(() => repository.joinByCode(code: 'ABC123', user: user)).called(1);
  });

  testWidgets('link invalido mostra erro e permite voltar', (tester) async {
    final repository = _MockRepository();
    when(
      () => repository.joinByCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    ).thenThrow(const InvalidInviteCodeException());

    await tester.pumpWidget(buildSubject(repository));
    await tester.pumpAndSettle();

    expect(find.text('Link de convite inválido'), findsOneWidget);
    expect(find.text('Voltar para minhas setlists'), findsOneWidget);
  });
}
