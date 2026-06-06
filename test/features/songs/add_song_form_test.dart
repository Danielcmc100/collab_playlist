import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/songs/application/song_providers.dart';
import 'package:collab_playlist/features/songs/data/song_repository.dart';
import 'package:collab_playlist/features/songs/presentation/add_song_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeRepo extends Mock implements SongRepository {}

class _FakeAppUser extends Fake implements AppUser {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeAppUser());
  });

  late _FakeRepo repo;

  setUp(() {
    repo = _FakeRepo();
    when(
      () => repo.add(
        playlistId: any(named: 'playlistId'),
        title: any(named: 'title'),
        artist: any(named: 'artist'),
        genre: any(named: 'genre'),
        link: any(named: 'link'),
        by: any(named: 'by'),
      ),
    ).thenAnswer((_) async {});
  });

  Widget buildSubject() {
    return ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWith((ref) => repo),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(uid: 'u1', name: 'A')),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AddSongForm(playlistId: 'p1')),
      ),
    );
  }

  testWidgets('empty title shows validation error and does not call add',
      (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pump();

    await tester.tap(find.text('Adicionar'));
    await tester.pump();

    expect(find.text('Informe o título'), findsOneWidget);
    verifyNever(
      () => repo.add(
        playlistId: any(named: 'playlistId'),
        title: any(named: 'title'),
        artist: any(named: 'artist'),
        genre: any(named: 'genre'),
        link: any(named: 'link'),
        by: any(named: 'by'),
      ),
    );
  });

  testWidgets('selecting genre and entering title calls add once',
      (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Título'),
      'Garota de Ipanema',
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'Rock'));
    await tester.pump();

    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    final captured = verify(
      () => repo.add(
        playlistId: 'p1',
        title: captureAny(named: 'title'),
        artist: any(named: 'artist'),
        genre: captureAny(named: 'genre'),
        link: any(named: 'link'),
        by: any(named: 'by'),
      ),
    ).captured;

    expect(captured[0], 'Garota de Ipanema');
    expect(captured[1], 'Rock');
  });
}
