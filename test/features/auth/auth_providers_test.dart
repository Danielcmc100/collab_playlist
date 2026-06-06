import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/data/auth_repository.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  test('authStateProvider emite o AppUser do repositorio', () async {
    final repo = _MockAuthRepository();
    const user = AppUser(uid: 'u1', name: 'Ana');
    when(() => repo.authStateChanges())
        .thenAnswer((_) => Stream<AppUser?>.value(user));

    final container = ProviderContainer.test(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    // Mantem o provider ativo enquanto o stream emite.
    container.listen(authStateProvider, (prev, next) {});

    final result = await container.read(authStateProvider.future);

    expect(result, user);
  });

  test('authStateProvider emite null quando deslogado', () async {
    final repo = _MockAuthRepository();
    when(() => repo.authStateChanges())
        .thenAnswer((_) => Stream<AppUser?>.value(null));

    final container = ProviderContainer.test(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    container.listen(authStateProvider, (prev, next) {});

    final result = await container.read(authStateProvider.future);

    expect(result, isNull);
  });
}
