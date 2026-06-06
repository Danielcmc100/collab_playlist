import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/utils/link_provider.dart';
import '../domain/song.dart';
import '../domain/track_metadata.dart';

/// Servico de metadados 100% client-side, sem chave/segredo.
///
/// - Busca por nome: iTunes Search API (publica, com CORS).
/// - Enriquecimento por link: oEmbed do Spotify/YouTube.
///
/// Nenhum metodo propaga excecao: falha de rede/parse vira lista vazia ou
/// `null`, deixando o fluxo manual sempre disponivel.
class MetadataService {
  MetadataService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const _itunesAuthority = 'itunes.apple.com';
  static const _searchLimit = 15;

  /// Busca faixas por nome na iTunes Search API.
  ///
  /// Retorna ate [_searchLimit] resultados. Query vazia, erro de rede ou
  /// status != 200 retornam `[]`.
  Future<List<TrackMetadata>> searchByName(String query) async {
    final term = query.trim();
    if (term.isEmpty) return const <TrackMetadata>[];

    final uri = Uri.https(_itunesAuthority, '/search', <String, String>{
      'term': term,
      'entity': 'song',
      'limit': '$_searchLimit',
    });

    try {
      final res = await _client.get(uri);
      if (res.statusCode != 200) return const <TrackMetadata>[];

      final body = jsonDecode(res.body);
      final results = (body is Map<String, dynamic>) ? body['results'] : null;
      if (results is! List) return const <TrackMetadata>[];

      final out = <TrackMetadata>[];
      for (final item in results) {
        if (item is! Map<String, dynamic>) continue;
        final title = item['trackName'];
        if (title is! String || title.isEmpty) continue;
        out.add(
          TrackMetadata(
            title: title,
            artist: item['artistName'] as String?,
            coverUrl: _upgradeArtwork(item['artworkUrl100'] as String?),
            link: item['trackViewUrl'] as String?,
            provider: SongProvider.other,
          ),
        );
      }
      return out;
    } catch (_) {
      return const <TrackMetadata>[];
    }
  }

  /// Enriquece a partir de um link colado via oEmbed do provider.
  ///
  /// Spotify/YouTube → [TrackMetadata]. Provider `other` ou qualquer falha
  /// retornam `null`.
  Future<TrackMetadata?> enrichFromLink(String url) async {
    final link = url.trim();
    if (link.isEmpty) return null;

    final provider = SongProvider.fromValue(providerFromUrl(link));
    final Uri uri;
    switch (provider) {
      case SongProvider.spotify:
        uri = Uri.https('open.spotify.com', '/oembed', <String, String>{
          'url': link,
        });
      case SongProvider.youtube:
        uri = Uri.https('www.youtube.com', '/oembed', <String, String>{
          'url': link,
          'format': 'json',
        });
      case SongProvider.other:
        return null;
    }

    try {
      final res = await _client.get(uri);
      if (res.statusCode != 200) return null;

      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;

      final title = body['title'];
      if (title is! String || title.isEmpty) return null;

      return TrackMetadata(
        title: title,
        // Spotify oEmbed nao fornece artista; YouTube usa author_name.
        artist: provider == SongProvider.youtube
            ? body['author_name'] as String?
            : null,
        coverUrl: body['thumbnail_url'] as String?,
        link: link,
        provider: provider,
      );
    } catch (_) {
      return null;
    }
  }

  /// Sobe a resolucao da capa do iTunes (`100x100bb` → `300x300bb`).
  static String? _upgradeArtwork(String? url) {
    if (url == null || url.isEmpty) return url;
    return url.replaceAll('100x100bb', '300x300bb');
  }
}
