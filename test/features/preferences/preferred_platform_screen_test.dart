import 'package:collab_playlist/features/preferences/application/preferred_platform_providers.dart';
import 'package:collab_playlist/features/preferences/domain/music_platform.dart';
import 'package:collab_playlist/features/preferences/presentation/preferred_platform_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows all supported platforms and saves selection', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PreferredPlatformScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Spotify'), findsOneWidget);
    expect(find.text('YouTube Music'), findsOneWidget);
    expect(find.text('Apple Music'), findsOneWidget);

    await tester.tap(find.text('YouTube Music'));
    await tester.pumpAndSettle();

    expect(
      container.read(preferredPlatformProvider).value,
      MusicPlatform.youtubeMusic,
    );
  });
}
