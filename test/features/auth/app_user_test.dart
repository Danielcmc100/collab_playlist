import 'package:collab_playlist/features/auth/domain/app_user.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockUser extends Mock implements User {}

void main() {
  group('AppUser.fromFirebaseUser', () {
    test('mapeia campos de um User do firebase', () {
      final user = _MockUser();
      when(() => user.uid).thenReturn('abc123');
      when(() => user.displayName).thenReturn('Ana Silva');
      when(() => user.photoURL).thenReturn('https://img/ana.png');
      when(() => user.email).thenReturn('ana@example.com');

      final appUser = AppUser.fromFirebaseUser(user);

      expect(appUser.uid, 'abc123');
      expect(appUser.name, 'Ana Silva');
      expect(appUser.photoUrl, 'https://img/ana.png');
      expect(appUser.email, 'ana@example.com');
    });

    test('mantem campos opcionais nulos', () {
      final user = _MockUser();
      when(() => user.uid).thenReturn('xyz');
      when(() => user.displayName).thenReturn(null);
      when(() => user.photoURL).thenReturn(null);
      when(() => user.email).thenReturn(null);

      final appUser = AppUser.fromFirebaseUser(user);

      expect(appUser.uid, 'xyz');
      expect(appUser.name, isNull);
      expect(appUser.photoUrl, isNull);
      expect(appUser.email, isNull);
    });
  });

  group('value equality', () {
    test('iguais quando todos os campos coincidem', () {
      const a = AppUser(
        uid: 'u1',
        name: 'Bob',
        photoUrl: 'p',
        email: 'b@x.com',
      );
      const b = AppUser(
        uid: 'u1',
        name: 'Bob',
        photoUrl: 'p',
        email: 'b@x.com',
      );

      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('diferentes quando algum campo difere', () {
      const a = AppUser(uid: 'u1', name: 'Bob');
      const b = AppUser(uid: 'u2', name: 'Bob');

      expect(a, isNot(equals(b)));
    });
  });
}
