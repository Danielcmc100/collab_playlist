import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// App router shell. Routes: /login, / (home), /playlist/:id.
///
/// Auth redirect is wired in T8 (reads authStateProvider). Screen bodies are
/// replaced by feature screens in later tasks; placeholders here keep the shell
/// navigable.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const _Placeholder(label: 'Login'),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const _Placeholder(label: 'Playlists'),
      ),
      GoRoute(
        path: '/playlist/:id',
        name: 'playlist',
        builder: (context, state) =>
            _Placeholder(label: 'Playlist ${state.pathParameters['id']}'),
      ),
    ],
  );
});

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(child: Text(label)),
    );
  }
}
