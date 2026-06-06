import 'package:collab_playlist/features/playlists/application/playlist_providers.dart';
import 'package:collab_playlist/features/playlists/domain/playlist.dart';
import 'package:collab_playlist/features/playlists/presentation/playlists_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Playlist _fixture(String id, String name, String code) {
  return Playlist(
    id: id,
    name: name,
    ownerId: 'owner-1',
    code: code,
    memberIds: const ['owner-1'],
    members: const {},
    createdAt: DateTime(2024, 1, 1),
  );
}

void main() {
  testWidgets('renders both playlist names from AsyncData', (tester) async {
    final playlists = [
      _fixture('p1', 'Show Acustico', 'ABC123'),
      _fixture('p2', 'Ensaio Banda', 'XYZ789'),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPlaylistsProvider.overrideWith((ref) => Stream.value(playlists)),
        ],
        child: const MaterialApp(home: PlaylistsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Show Acustico'), findsOneWidget);
    expect(find.text('Ensaio Banda'), findsOneWidget);
  });

  testWidgets('shows empty-state message when list is empty', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPlaylistsProvider
              .overrideWith((ref) => Stream.value(<Playlist>[])),
        ],
        child: const MaterialApp(home: PlaylistsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nenhuma setlist ainda'), findsOneWidget);
  });

  testWidgets('create dialog shows validation error on blank name',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myPlaylistsProvider
              .overrideWith((ref) => Stream.value(<Playlist>[])),
        ],
        child: const MaterialApp(home: PlaylistsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    // Confirm with a blank name.
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(find.text('Informe um nome'), findsOneWidget);
    // Dialog still open (no navigation triggered).
    expect(find.text('Nova setlist'), findsOneWidget);
  });
}
