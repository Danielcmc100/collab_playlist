import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/songs/application/song_providers.dart';
import 'package:collab_playlist/features/songs/data/metadata_service.dart';
import 'package:collab_playlist/features/songs/data/song_repository.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:collab_playlist/features/songs/domain/track_metadata.dart';
import 'package:collab_playlist/features/songs/presentation/add_song_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeRepo extends Mock implements SongRepository {}

class _FakeMetadataService extends Mock implements MetadataService {}

class _FakeAppUser extends Fake implements AppUser {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeAppUser());
  });

  late _FakeRepo repo;
  late _FakeMetadataService metadataService;

  setUp(() {
    repo = _FakeRepo();
    metadataService = _FakeMetadataService();
    when(
      () => repo.add(
        playlistId: any(named: 'playlistId'),
        title: any(named: 'title'),
        artist: any(named: 'artist'),
        genre: any(named: 'genre'),
        link: any(named: 'link'),
        coverUrl: any(named: 'coverUrl'),
        by: any(named: 'by'),
      ),
    ).thenAnswer((_) async {});
  });

  Widget buildSubject() {
    return ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWith((ref) => repo),
        metadataServiceProvider.overrideWith((ref) => metadataService),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(uid: 'u1', name: 'A')),
        ),
      ],
      child: const MaterialApp(
        home: Scaffold(body: AddSongForm(playlistId: 'p1')),
      ),
    );
  }

  testWidgets('empty title shows validation error and does not call add', (
    tester,
  ) async {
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
        coverUrl: any(named: 'coverUrl'),
        by: any(named: 'by'),
      ),
    );
  });

  testWidgets('selecting genre and entering title calls add once', (
    tester,
  ) async {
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
        coverUrl: any(named: 'coverUrl'),
        by: any(named: 'by'),
      ),
    ).captured;

    expect(captured[0], 'Garota de Ipanema');
    expect(captured[1], 'Rock');
  });

  testWidgets('busca, seleciona resultado e envia metadados travados', (
    tester,
  ) async {
    when(() => metadataService.searchByName('tempo perdido')).thenAnswer(
      (_) async => const [
        TrackMetadata(
          title: 'Tempo Perdido',
          artist: 'Legiao Urbana',
          coverUrl: 'https://example.com/cover.jpg',
          link: 'https://music.apple.com/track/1',
          provider: SongProvider.other,
        ),
      ],
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Buscar música'),
      'tempo perdido',
    );
    await tester.tap(find.byTooltip('Buscar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tempo Perdido'));
    await tester.pump();

    final titleInput = tester.widget<EditableText>(
      find.descendant(
        of: find.widgetWithText(TextFormField, 'Título'),
        matching: find.byType(EditableText),
      ),
    );
    expect(titleInput.readOnly, isTrue);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Rock'));
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    verify(
      () => repo.add(
        playlistId: 'p1',
        title: 'Tempo Perdido',
        artist: 'Legiao Urbana',
        genre: 'Rock',
        link: 'https://music.apple.com/track/1',
        coverUrl: 'https://example.com/cover.jpg',
        by: any(named: 'by'),
      ),
    ).called(1);
  });

  testWidgets('modo manual enriquece link ao submeter o campo', (tester) async {
    when(
      () => metadataService.enrichFromLink('https://youtu.be/video'),
    ).thenAnswer(
      (_) async => const TrackMetadata(
        title: 'Artista - Musica',
        artist: 'Canal Oficial',
        coverUrl: 'https://example.com/youtube.jpg',
        link: 'https://youtu.be/video',
        provider: SongProvider.youtube,
      ),
    );

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inserir manualmente'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Link'),
      'https://youtu.be/video',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Artista - Musica'), findsOneWidget);
    expect(find.text('Canal Oficial'), findsOneWidget);
  });
}
