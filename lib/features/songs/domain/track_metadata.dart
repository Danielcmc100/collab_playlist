import 'song.dart';

/// Metadados de uma faixa obtidos de uma fonte externa (iTunes Search / oEmbed).
///
/// Objeto de transporte entre [MetadataService] e a UI. Imutavel. Nao e
/// persistido no Firestore: a UI copia os campos para o formulario e o
/// repositorio persiste um [Song].
class TrackMetadata {
  const TrackMetadata({
    required this.title,
    this.artist,
    this.coverUrl,
    this.link,
    required this.provider,
  });

  /// Titulo da faixa.
  final String title;

  /// Artista, quando a fonte fornece (Spotify oEmbed nao fornece).
  final String? artist;

  /// URL da capa (CDN externa). Nao baixamos/hospedamos.
  final String? coverUrl;

  /// Link canonico da fonte (ex.: `trackViewUrl` do iTunes/Apple Music).
  final String? link;

  /// Provider de origem do link/metadado.
  final SongProvider provider;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrackMetadata &&
          runtimeType == other.runtimeType &&
          title == other.title &&
          artist == other.artist &&
          coverUrl == other.coverUrl &&
          link == other.link &&
          provider == other.provider;

  @override
  int get hashCode => Object.hash(title, artist, coverUrl, link, provider);
}
