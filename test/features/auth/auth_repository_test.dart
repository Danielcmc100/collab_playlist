import 'package:collab_playlist/features/auth/data/auth_repository.dart';
import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockFirebaseAuth extends Mock implements FirebaseAuth {}

class _MockUser extends Mock implements User {}

void main() {
  late _MockFirebaseAuth auth;

  setUp(() {
    auth = _MockFirebaseAuth();
  });

  group('authStateChanges', () {
    test('mapeia User para AppUser', () {
      final user = _MockUser();
      when(() => user.uid).thenReturn('u1');
      when(() => user.displayName).thenReturn('Ana');
      when(() => user.photoURL).thenReturn(null);
      when(() => user.email).thenReturn('ana@x.com');
      when(() => auth.authStateChanges())
          .thenAnswer((_) => Stream<User?>.value(user));

      final repo = AuthRepository(firebaseAuth: auth);

      expect(
        repo.authStateChanges(),
        emits(const AppUser(uid: 'u1', name: 'Ana', email: 'ana@x.com')),
      );
    });

    test('mapeia null para null (deslogado)', () {
      when(() => auth.authStateChanges())
          .thenAnswer((_) => Stream<User?>.value(null));

      final repo = AuthRepository(firebaseAuth: auth);

      expect(repo.authStateChanges(), emits(isNull));
    });

    test('emite multiplos estados em sequencia', () {
      final user = _MockUser();
      when(() => user.uid).thenReturn('u2');
      when(() => user.displayName).thenReturn(null);
      when(() => user.photoURL).thenReturn(null);
      when(() => user.email).thenReturn(null);
      when(() => auth.authStateChanges())
          .thenAnswer((_) => Stream<User?>.fromIterable([null, user]));

      final repo = AuthRepository(firebaseAuth: auth);

      expect(
        repo.authStateChanges(),
        emitsInOrder([isNull, const AppUser(uid: 'u2')]),
      );
    });
  });

  group('signOut', () {
    test('chama firebaseAuth.signOut()', () async {
      when(() => auth.signOut()).thenAnswer((_) async {});

      final repo = AuthRepository(firebaseAuth: auth);
      // Em ambiente de teste kIsWeb e false; GoogleSignIn.instance.signOut()
      // nao tem plataforma registrada, entao apenas garantimos a chamada do
      // firebase mockado via try/catch do fluxo Google nao testavel.
      try {
        await repo.signOut();
      } catch (_) {
        // GoogleSignIn nativo nao disponivel em teste; ignorado.
      }

      verify(() => auth.signOut()).called(1);
    });
  });
}
