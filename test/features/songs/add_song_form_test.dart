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

  Widget buildBottomSheetSubject() {
    return ProviderScope(
      overrides: [
        songRepositoryProvider.overrideWith((ref) => repo),
        metadataServiceProvider.overrideWith((ref) => metadataService),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(uid: 'u1', name: 'A')),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                builder: (_) => const AddSongForm(playlistId: 'p1'),
              ),
              child: const Text('Abrir busca'),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('exibe somente busca, sem formulario manual', (tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Buscar música'), findsOneWidget);
    expect(find.text('Título'), findsNothing);
    expect(find.text('Artista'), findsNothing);
    expect(find.text('Link'), findsNothing);
    expect(find.text('Gênero'), findsNothing);
    expect(find.text('Inserir manualmente'), findsNothing);
    expect(find.text('Adicionar'), findsNothing);
  });

  testWidgets('selecionar resultado adiciona musica imediatamente', (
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
    await tester.pumpAndSettle();

    verify(
      () => repo.add(
        playlistId: 'p1',
        title: 'Tempo Perdido',
        artist: 'Legiao Urbana',
        genre: '',
        link: 'https://music.apple.com/track/1',
        coverUrl: 'https://example.com/cover.jpg',
        by: any(named: 'by'),
      ),
    ).called(1);
  });

  testWidgets('selecionar resultado fecha o bottom sheet', (tester) async {
    when(() => metadataService.searchByName('tempo perdido')).thenAnswer(
      (_) async => const [
        TrackMetadata(
          title: 'Tempo Perdido',
          artist: 'Legiao Urbana',
          link: 'https://music.apple.com/track/1',
          provider: SongProvider.other,
        ),
      ],
    );

    await tester.pumpWidget(buildBottomSheetSubject());
    await tester.tap(find.text('Abrir busca'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Buscar música'),
      'tempo perdido',
    );
    await tester.tap(find.byTooltip('Buscar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tempo Perdido'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Abrir busca'), findsOneWidget);
  });

  testWidgets('busca sem resultado informa sem oferecer modo manual', (
    tester,
  ) async {
    when(
      () => metadataService.searchByName('desconhecida'),
    ).thenAnswer((_) async => const []);

    await tester.pumpWidget(buildSubject());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Buscar música'),
      'desconhecida',
    );
    await tester.tap(find.byTooltip('Buscar'));
    await tester.pump();

    expect(find.text('Nenhuma música encontrada.'), findsOneWidget);
    expect(find.text('Inserir manualmente'), findsNothing);
  });
}
