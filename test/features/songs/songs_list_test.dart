import 'package:collab_playlist/features/songs/application/song_providers.dart';
import 'package:collab_playlist/features/songs/data/song_repository.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:collab_playlist/features/songs/presentation/songs_list.dart';
import 'package:collab_playlist/features/preferences/application/preferred_platform_providers.dart';
import 'package:collab_playlist/features/preferences/domain/music_platform.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _FakeRepo extends Mock implements SongRepository {}

class _SpotifyPreference extends PreferredPlatformNotifier {
  @override
  Future<MusicPlatform?> build() async => MusicPlatform.spotify;
}

Song _song({
  required String id,
  required String title,
  String? artist,
  String? authorName,
  double order = 0,
  String? coverUrl,
}) {
  return Song(
    id: id,
    title: title,
    artist: artist,
    genre: 'rock',
    link: null,
    coverUrl: coverUrl,
    provider: SongProvider.other,
    addedBy: SongAuthor(uid: 'u-$id', name: authorName),
    order: order,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  late _FakeRepo repo;

  final song1 = _song(id: 's1', title: 'Primeira', artist: 'A1', order: 1000);
  final song2 = _song(id: 's2', title: 'Segunda', artist: 'A2', order: 2000);
  final song3 = _song(id: 's3', title: 'Terceira', artist: 'A3', order: 3000);

  setUp(() {
    repo = _FakeRepo();
    when(
      () => repo.remove(
        playlistId: any(named: 'playlistId'),
        songId: any(named: 'songId'),
      ),
    ).thenAnswer((_) async {});
  });

  Widget harness() {
    return ProviderScope(
      overrides: [
        songsProvider(
          'p1',
        ).overrideWith((ref) => Stream.value([song1, song2, song3])),
        songRepositoryProvider.overrideWith((ref) => repo),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SongsList(playlistId: 'p1')),
      ),
    );
  }

  testWidgets('renders all song titles', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    expect(find.text('Primeira'), findsOneWidget);
    expect(find.text('Segunda'), findsOneWidget);
    expect(find.text('Terceira'), findsOneWidget);
    expect(find.byType(ReorderableListView), findsOneWidget);
  });

  testWidgets('tapping remove calls repo.remove once', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pumpAndSettle();

    final removeButtons = find.byIcon(Icons.delete_outline);
    expect(removeButtons, findsNWidgets(3));

    await tester.tap(removeButtons.first);
    await tester.pumpAndSettle();

    verify(() => repo.remove(playlistId: 'p1', songId: 's1')).called(1);
  });

  testWidgets('renders network cover when song has coverUrl', (tester) async {
    final covered = _song(
      id: 'covered',
      title: 'Com capa',
      coverUrl: 'https://example.com/cover.jpg',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsProvider('p1').overrideWith((ref) => Stream.value([covered])),
          songRepositoryProvider.overrideWith((ref) => repo),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SongsList(playlistId: 'p1')),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('opens song search in preferred platform', (tester) async {
    Uri? launchedUri;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songsProvider('p1').overrideWith((ref) => Stream.value([song1])),
          songRepositoryProvider.overrideWith((ref) => repo),
          preferredPlatformProvider.overrideWith(_SpotifyPreference.new),
          songUrlLauncherProvider.overrideWith(
            (ref) => (uri) async {
              launchedUri = uri;
              return true;
            },
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SongsList(playlistId: 'p1')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Primeira'));
    await tester.pumpAndSettle();

    expect(
      launchedUri.toString(),
      'https://open.spotify.com/search/Primeira%20A1',
    );
  });
}
