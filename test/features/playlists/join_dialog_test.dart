import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/playlists/application/playlist_providers.dart';
import 'package:collab_playlist/features/playlists/data/playlist_repository.dart';
import 'package:collab_playlist/features/playlists/presentation/join_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeRepo extends Mock implements PlaylistRepository {}

Widget _wrap(PlaylistRepository repo) {
  return ProviderScope(
    overrides: [
      playlistRepositoryProvider.overrideWithValue(repo),
      authStateProvider.overrideWith(
        (ref) => Stream.value(const AppUser(uid: 'u1', name: 'A')),
      ),
    ],
    child: const MaterialApp(
      home: Scaffold(body: JoinByCodeDialog()),
    ),
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(const AppUser(uid: 'fallback'));
  });

  testWidgets('codigo invalido mostra erro inline e nao fecha', (tester) async {
    final repo = _FakeRepo();
    when(
      () => repo.joinByCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    ).thenThrow(const InvalidInviteCodeException());

    await tester.pumpWidget(_wrap(repo));
    // Garante que o authStateProvider emitiu o AppUser.
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'abc123');
    await tester.tap(find.text('Entrar'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Código inválido'), findsOneWidget);
    // Dialogo continua aberto.
    expect(find.byType(JoinByCodeDialog), findsOneWidget);

    verify(
      () => repo.joinByCode(
        code: 'ABC123',
        user: any(named: 'user'),
      ),
    ).called(1);
  });

  testWidgets('codigo vazio mostra validacao e nao chama o repo',
      (tester) async {
    final repo = _FakeRepo();
    when(
      () => repo.joinByCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    ).thenAnswer((_) async {});

    await tester.pumpWidget(_wrap(repo));
    await tester.pump();

    await tester.tap(find.text('Entrar'));
    await tester.pump();

    expect(find.text('Informe o código'), findsOneWidget);

    verifyNever(
      () => repo.joinByCode(
        code: any(named: 'code'),
        user: any(named: 'user'),
      ),
    );
  });
}
