import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/preferred_platform_providers.dart';
import '../domain/music_platform.dart';

class PreferredPlatformScreen extends ConsumerWidget {
  const PreferredPlatformScreen({super.key});

  IconData _icon(MusicPlatform platform) {
    return switch (platform) {
      MusicPlatform.spotify => Icons.music_note,
      MusicPlatform.youtubeMusic => Icons.smart_display,
      MusicPlatform.appleMusic => Icons.apple,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(preferredPlatformProvider);
    final saving = preference.isLoading;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Onde voce ouve musica?',
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Ao tocar em uma faixa, vamos abri-la na sua plataforma preferida.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              for (final platform in MusicPlatform.values) ...[
                FilledButton.tonalIcon(
                  onPressed: saving
                      ? null
                      : () => ref
                            .read(preferredPlatformProvider.notifier)
                            .select(platform),
                  icon: Icon(_icon(platform)),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(platform.label),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
