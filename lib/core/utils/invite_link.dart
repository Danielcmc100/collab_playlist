const String inviteLinkBaseUrl = 'https://collab-setlists.web.app';

/// Gera o link canonico usado para entrar em uma playlist.
String buildInviteLink(String code) {
  final normalizedCode = code.trim().toUpperCase();
  return Uri.parse(
    inviteLinkBaseUrl,
  ).replace(pathSegments: <String>['join', normalizedCode]).toString();
}
