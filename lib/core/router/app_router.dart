import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/playlists/presentation/join_playlist_screen.dart';
import '../../features/playlists/presentation/playlist_detail_screen.dart';
import '../../features/playlists/presentation/playlists_screen.dart';
import '../../features/preferences/application/preferred_platform_providers.dart';
import '../../features/preferences/domain/music_platform.dart';
import '../../features/preferences/presentation/preferred_platform_screen.dart';

/// App router shell. Routes: /login, / (home), /playlist/:id.
///
/// O redirect e dirigido por [authStateProvider]: deslogado vai para /login,
/// logado em /login vai para /. Enquanto o estado carrega (sessao do Firebase
/// sendo restaurada) mostra uma splash, evitando flicker.
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final preferredPlatform = ref.read(preferredPlatformProvider);
      return appRedirect(
        authState: authState,
        preferredPlatform: preferredPlatform,
        location: state.uri.toString(),
      );
    },
    refreshListenable: _RouterStateListenable(ref),
    routes: [
      GoRoute(
        path: _splashPath,
        name: 'splash',
        builder: (context, state) => const _Splash(),
      ),
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: _choosePlatformPath,
        name: 'choose-platform',
        builder: (context, state) => const PreferredPlatformScreen(),
      ),
      GoRoute(
        path: '/',
        name: 'home',
        builder: (context, state) => const PlaylistsScreen(),
      ),
      GoRoute(
        path: '/join/:code',
        name: 'join-playlist',
        builder: (context, state) =>
            JoinPlaylistScreen(code: state.pathParameters['code']!),
      ),
      GoRoute(
        path: '/playlist/:id',
        name: 'playlist',
        builder: (context, state) =>
            PlaylistDetailScreen(playlistId: state.pathParameters['id']!),
      ),
    ],
  );
});

String? appRedirect({
  required AsyncValue<AppUser?> authState,
  required AsyncValue<MusicPlatform?> preferredPlatform,
  required String location,
}) {
  final uri = Uri.parse(location);
  final preservedLocation = _safeRedirect(uri.queryParameters['redirect']);

  if (preferredPlatform.isLoading) {
    if (uri.path == _splashPath) return null;
    final destination = preservedLocation ?? location;
    return _preservesDestination(Uri.parse(destination).path)
        ? _splashTarget(destination)
        : _splashPath;
  }

  if (preferredPlatform.value == null) {
    if (uri.path == _choosePlatformPath) return null;
    final destination = preservedLocation ?? location;
    return _preservesDestination(Uri.parse(destination).path)
        ? '$_choosePlatformPath?redirect=${Uri.encodeComponent(destination)}'
        : _choosePlatformPath;
  }

  final destination =
      (uri.path == _splashPath || uri.path == _choosePlatformPath) &&
          preservedLocation != null
      ? preservedLocation
      : location;
  final authTarget = authRedirect(authState: authState, location: destination);
  if (authTarget != null) return authTarget;

  if (destination != location) return destination;
  if (uri.path == _choosePlatformPath) return '/';
  return null;
}

/// Decide o destino do redirect a partir do estado de autenticacao.
///
/// Retorna null quando nenhum redirecionamento e necessario. Durante o
/// carregamento retorna null (a splash e exibida pelo loose-route abaixo).
/// Funcao pura, exposta para testes.
String? authRedirect({
  required AsyncValue<AppUser?> authState,
  required String location,
}) {
  final uri = Uri.parse(location);

  // Ainda carregando a sessao: nao redireciona; a tela atual exibe splash.
  if (authState.isLoading) {
    return uri.path == _splashPath ? null : _splashTarget(location);
  }

  final user = authState.value;
  final loggingIn = uri.path == '/login';

  if (user == null) {
    if (loggingIn) return null;
    return _preservesDestination(uri.path)
        ? '/login?redirect=${Uri.encodeComponent(location)}'
        : '/login';
  }

  // Autenticado: sai de /login ou da splash para a home.
  if (loggingIn || uri.path == _splashPath) {
    return _safeRedirect(uri.queryParameters['redirect']) ?? '/';
  }

  return null;
}

String _splashTarget(String location) {
  if (!_preservesDestination(Uri.parse(location).path) && location != '/') {
    return _splashPath;
  }
  return '$_splashPath?redirect=${Uri.encodeComponent(location)}';
}

bool _preservesDestination(String path) => path.startsWith('/join/');

String? _safeRedirect(String? value) {
  if (value == null || !value.startsWith('/') || value.startsWith('//')) {
    return null;
  }
  return value;
}

const _splashPath = '/splash';
const _choosePlatformPath = '/choose-platform';

/// Adapta os estados que controlam redirects para um [Listenable].
class _RouterStateListenable extends ChangeNotifier {
  _RouterStateListenable(Ref ref) {
    _authSub = ref.listen<AsyncValue<AppUser?>>(
      authStateProvider,
      (previous, next) => notifyListeners(),
      fireImmediately: true,
    );
    _preferenceSub = ref.listen<AsyncValue<MusicPlatform?>>(
      preferredPlatformProvider,
      (previous, next) => notifyListeners(),
      fireImmediately: true,
    );
    ref.onDispose(() {
      _authSub.close();
      _preferenceSub.close();
    });
  }

  late final ProviderSubscription<AsyncValue<AppUser?>> _authSub;
  late final ProviderSubscription<AsyncValue<MusicPlatform?>> _preferenceSub;
}

/// Splash exibida enquanto o estado de autenticacao carrega.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(child: Center(child: CircularProgressIndicator())),
    );
  }
}
