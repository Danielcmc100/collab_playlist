import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/application/auth_providers.dart';
import '../application/playlist_providers.dart';

/// Resolve um link de convite, adiciona o usuario atual e abre a playlist.
class JoinPlaylistScreen extends ConsumerStatefulWidget {
  const JoinPlaylistScreen({super.key, required this.code});

  final String code;

  @override
  ConsumerState<JoinPlaylistScreen> createState() => _JoinPlaylistScreenState();
}

class _JoinPlaylistScreenState extends ConsumerState<JoinPlaylistScreen> {
  bool _started = false;
  bool _failed = false;

  Future<void> _join() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    try {
      final playlistId = await ref
          .read(playlistRepositoryProvider)
          .joinByCode(code: widget.code, user: user);
      if (mounted) {
        context.go('/playlist/$playlistId');
      }
    } catch (_) {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    if (user != null && !_started) {
      _started = true;
      Future<void>.microtask(_join);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Entrar na setlist')),
      body: SafeArea(
        top: false,
        child: Center(
          child: _failed
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Link de convite inválido'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Voltar para minhas setlists'),
                    ),
                  ],
                )
              : const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Entrando na setlist...'),
                  ],
                ),
        ),
      ),
    );
  }
}
