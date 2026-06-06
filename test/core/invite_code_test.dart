import 'dart:math';

import 'package:collab_playlist/core/utils/invite_code.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('generateInviteCode', () {
    test('retorna string de 6 caracteres', () {
      expect(generateInviteCode().length, 6);
    });

    test('todos os caracteres pertencem ao alfabeto permitido', () {
      final allowed = inviteCodeAlphabet.split('').toSet();
      // Gera varios para reduzir a chance de falsos positivos.
      for (var i = 0; i < 200; i++) {
        final code = generateInviteCode();
        for (final char in code.split('')) {
          expect(allowed.contains(char), isTrue,
              reason: 'Caractere "$char" fora do alfabeto');
        }
      }
    });

    test('gera valores variados ao longo de muitas chamadas', () {
      final codes = <String>{};
      for (var i = 0; i < 100; i++) {
        codes.add(generateInviteCode());
      }
      expect(codes.length, greaterThan(1));
    });

    test('e deterministico com um Random semeado', () {
      final expected = generateInviteCode(Random(42));
      final again = generateInviteCode(Random(42));
      expect(again, expected);
      expect(expected.length, 6);
    });
  });
}
