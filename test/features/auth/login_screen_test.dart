import 'dart:async';

import 'package:collab_playlist/features/auth/application/auth_providers.dart';
import 'package:collab_playlist/features/auth/data/auth_repository.dart';
import 'package:collab_playlist/features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

Widget _wrap(AuthRepository repo) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repo)],
    child: const MaterialApp(home: LoginScreen()),
  );
}

void main() {
  testWidgets('conteudo respeita a area segura do dispositivo', (tester) async {
    final repo = _MockAuthRepository();

    await tester.pumpWidget(_wrap(repo));

    expect(
      find.descendant(
        of: find.byType(Scaffold),
        matching: find.byType(SafeArea),
      ),
      findsOneWidget,
    );
  });

  testWidgets('toca no botao dispara signInWithGoogle', (tester) async {
    final repo = _MockAuthRepository();
    when(() => repo.signInWithGoogle()).thenAnswer((_) async {});

    await tester.pumpWidget(_wrap(repo));

    expect(find.text('Entrar com Google'), findsOneWidget);

    await tester.tap(find.text('Entrar com Google'));
    await tester.pump();

    verify(() => repo.signInWithGoogle()).called(1);
  });

  testWidgets('mostra loading durante a chamada assincrona', (tester) async {
    final repo = _MockAuthRepository();
    final completer = Completer<void>();
    when(() => repo.signInWithGoogle()).thenAnswer((_) => completer.future);

    await tester.pumpWidget(_wrap(repo));

    await tester.tap(find.text('Entrar com Google'));
    await tester.pump();

    // Enquanto o future nao completa, mostra o indicador.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Entrar com Google'), findsNothing);

    completer.complete();
    await tester.pumpAndSettle();

    // Apos completar, o botao volta.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Entrar com Google'), findsOneWidget);
  });

  testWidgets('mostra SnackBar de erro quando falha', (tester) async {
    final repo = _MockAuthRepository();
    when(() => repo.signInWithGoogle()).thenThrow(Exception('boom'));

    await tester.pumpWidget(_wrap(repo));

    await tester.tap(find.text('Entrar com Google'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Falha ao entrar. Tente novamente.'), findsOneWidget);
  });
}
