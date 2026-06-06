/// Detecta o provider a partir de uma URL.
///
/// Retorna um id de provider como [String]: 'spotify' | 'youtube' | 'other'.
/// O repositório (tarefa posterior) mapeia String -> SongProvider.
String providerFromUrl(String? url) {
  // null, vazio ou só espaços -> 'other'
  if (url == null || url.trim().isEmpty) {
    return 'other';
  }

  final lowered = url.toLowerCase();

  // Tenta extrair o host via Uri; cai para a string crua se falhar.
  String haystack = lowered;
  final uri = Uri.tryParse(lowered);
  if (uri != null && uri.host.isNotEmpty) {
    haystack = uri.host;
  }

  // Prioriza match no host; fallback para substring na string crua.
  if (haystack.contains('spotify') || lowered.contains('spotify')) {
    return 'spotify';
  }
  if (haystack.contains('youtube') ||
      haystack.contains('youtu.be') ||
      lowered.contains('youtube') ||
      lowered.contains('youtu.be')) {
    return 'youtube';
  }

  return 'other';
}
