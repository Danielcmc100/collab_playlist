import 'dart:math';

/// Alfabeto permitido: A-Z e 0-9.
const String inviteCodeAlphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';

/// Comprimento padrao do codigo de convite.
const int inviteCodeLength = 6;

/// Gera um codigo de convite de 6 caracteres usando [inviteCodeAlphabet].
///
/// Aceita um [random] injetavel para tornar a geracao deterministica em testes.
/// Quando ausente, usa [Random.secure] para maior aleatoriedade.
String generateInviteCode([Random? random]) {
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < inviteCodeLength; i++) {
    buffer.write(inviteCodeAlphabet[rng.nextInt(inviteCodeAlphabet.length)]);
  }
  return buffer.toString();
}
