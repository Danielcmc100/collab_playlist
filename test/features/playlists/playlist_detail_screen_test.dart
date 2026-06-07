import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:collab_playlist/features/playlists/application/playlist_providers.dart';
import 'package:collab_playlist/features/playlists/domain/playlist.dart';
import 'package:collab_playlist/features/playlists/presentation/playlist_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const playlistId = 'pl1';
  const ownerUid = 'owner-uid';
  const memberUid = 'member-uid';

  final playlistFixture = Playlist(
    id: playlistId,
    name: 'Show de Sexta',
    ownerId: ownerUid,
    code: 'ABC123',
    memberIds: const [ownerUid, memberUid],
    members: const {
      ownerUid: PlaylistMember(name: 'Alice Dona'),
      memberUid: PlaylistMember(name: 'Bob Membro'),
    },
    createdAt: DateTime(2026, 1, 1),
  );

  const ownerUser = AppUser(uid: ownerUid, name: 'Alice Dona');
  const memberUser = AppUser(uid: memberUid, name: 'Bob Membro');

  Widget buildSubject(AppUser currentUser) {
    return ProviderScope(
      overrides: [
        playlistProvider(
          playlistId,
        ).overrideWith((ref) => Stream.value(playlistFixture)),
        authStateProvider.overrideWith((ref) => Stream.value(currentUser)),
      ],
      child: const MaterialApp(
        home: PlaylistDetailScreen(playlistId: playlistId),
      ),
    );
  }

  testWidgets('owner sees member names and the delete button', (tester) async {
    await tester.pumpWidget(buildSubject(ownerUser));
    await tester.pumpAndSettle();

    expect(find.text('Alice Dona'), findsOneWidget);
    expect(find.text('Bob Membro'), findsOneWidget);
    expect(find.text('Excluir setlist'), findsOneWidget);
    expect(find.byTooltip('Copiar link de convite'), findsOneWidget);
    // Dono nao tem botao de sair.
    expect(find.text('Sair da setlist'), findsNothing);
  });

  testWidgets('shows explicit back button and protects body safe area', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(ownerUser));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Voltar'), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    final safeArea = scaffold.body! as SafeArea;
    expect(safeArea.top, isFalse);
    expect(safeArea.bottom, isTrue);
  });

  testWidgets('non-owner member sees leave button and no delete button', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(memberUser));
    await tester.pumpAndSettle();

    expect(find.text('Excluir setlist'), findsNothing);
    expect(find.text('Sair da setlist'), findsOneWidget);
    // Nomes ainda renderizam.
    expect(find.text('Bob Membro'), findsOneWidget);
  });

  testWidgets('add song bottom sheet respects device safe area', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject(ownerUser));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Adicionar'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(SafeArea),
      ),
      findsOneWidget,
    );
  });
}
