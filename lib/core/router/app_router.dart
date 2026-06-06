import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/auth/presentation/login_screen.dart';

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
      return authRedirect(authState: authState, location: state.uri.path);
    },
    // Reconstroi o redirect sempre que o estado de auth muda.
    refreshListenable: _AuthStateListenable(ref),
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

/// Decide o destino do redirect a partir do estado de autenticacao.
///
/// Retorna null quando nenhum redirecionamento e necessario. Durante o
/// carregamento retorna null (a splash e exibida pelo loose-route abaixo).
/// Funcao pura, exposta para testes.
String? authRedirect({
  required AsyncValue<AppUser?> authState,
  required String location,
}) {
  // Ainda carregando a sessao: nao redireciona; a tela atual exibe splash.
  if (authState.isLoading) {
    return location == _splashPath ? null : _splashPath;
  }

  final user = authState.value;
  final loggingIn = location == '/login';

  if (user == null) {
    return loggingIn ? null : '/login';
  }

  // Autenticado: sai de /login ou da splash para a home.
  if (loggingIn || location == _splashPath) {
    return '/';
  }

  return null;
}

const _splashPath = '/splash';

/// Adapta [authStateProvider] para um [Listenable] que o GoRouter observa.
class _AuthStateListenable extends ChangeNotifier {
  _AuthStateListenable(Ref ref) {
    _sub = ref.listen<AsyncValue<AppUser?>>(
      authStateProvider,
      (previous, next) => notifyListeners(),
      fireImmediately: true,
    );
    ref.onDispose(() => _sub.close());
  }

  late final ProviderSubscription<AsyncValue<AppUser?>> _sub;
}

/// Splash exibida enquanto o estado de autenticacao carrega.
class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}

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
