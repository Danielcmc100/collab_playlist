import 'dart:convert';

import 'package:collab_playlist/features/songs/data/metadata_service.dart';
import 'package:collab_playlist/features/songs/domain/song.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';

void main() {
  group('MetadataService.searchByName', () {
    test('consulta iTunes e mapeia resultados validos', () async {
      late Uri requestedUri;
      final service = MetadataService(
        client: MockClient((request) async {
          requestedUri = request.url;
          return Response(
            jsonEncode({
              'results': [
                {
                  'trackName': 'Tempo Perdido',
                  'artistName': 'Legiao Urbana',
                  'artworkUrl100': 'https://example.com/100x100bb/cover.jpg',
                  'trackViewUrl': 'https://music.apple.com/track/1',
                },
                {'artistName': 'Sem titulo'},
              ],
            }),
            200,
          );
        }),
      );

      final results = await service.searchByName(' tempo perdido ');

      expect(requestedUri.host, 'itunes.apple.com');
      expect(requestedUri.queryParameters['term'], 'tempo perdido');
      expect(requestedUri.queryParameters['entity'], 'song');
      expect(requestedUri.queryParameters['limit'], '15');
      expect(results, hasLength(1));
      expect(results.single.title, 'Tempo Perdido');
      expect(results.single.artist, 'Legiao Urbana');
      expect(
        results.single.coverUrl,
        'https://example.com/300x300bb/cover.jpg',
      );
      expect(results.single.link, 'https://music.apple.com/track/1');
      expect(results.single.provider, SongProvider.other);
    });

    test(
      'retorna vazio para query vazia, erro HTTP ou resposta invalida',
      () async {
        var calls = 0;
        final service = MetadataService(
          client: MockClient((request) async {
            calls++;
            return Response('invalid json', 500);
          }),
        );

        expect(await service.searchByName(' '), isEmpty);
        expect(calls, 0);
        expect(await service.searchByName('x'), isEmpty);
      },
    );
  });

  group('MetadataService.enrichFromLink', () {
    test('mapeia oEmbed do Spotify sem artista', () async {
      final service = MetadataService(
        client: MockClient((request) async {
          expect(request.url.host, 'open.spotify.com');
          expect(
            request.url.queryParameters['url'],
            'https://open.spotify.com/track/abc',
          );
          return Response(
            jsonEncode({
              'title': 'Mr. Brightside',
              'thumbnail_url': 'https://example.com/spotify.jpg',
            }),
            200,
          );
        }),
      );

      final result = await service.enrichFromLink(
        'https://open.spotify.com/track/abc',
      );

      expect(result?.title, 'Mr. Brightside');
      expect(result?.artist, isNull);
      expect(result?.coverUrl, 'https://example.com/spotify.jpg');
      expect(result?.provider, SongProvider.spotify);
    });

    test('mapeia oEmbed do YouTube com autor', () async {
      final service = MetadataService(
        client: MockClient((request) async {
          expect(request.url.host, 'www.youtube.com');
          expect(request.url.queryParameters['format'], 'json');
          return Response(
            jsonEncode({
              'title': 'Artista - Musica',
              'author_name': 'Canal Oficial',
              'thumbnail_url': 'https://example.com/youtube.jpg',
            }),
            200,
          );
        }),
      );

      final result = await service.enrichFromLink('https://youtu.be/video');

      expect(result?.title, 'Artista - Musica');
      expect(result?.artist, 'Canal Oficial');
      expect(result?.coverUrl, 'https://example.com/youtube.jpg');
      expect(result?.provider, SongProvider.youtube);
    });

    test('retorna null para provider outro ou falha', () async {
      var calls = 0;
      final service = MetadataService(
        client: MockClient((request) async {
          calls++;
          throw Exception('offline');
        }),
      );

      expect(await service.enrichFromLink('https://example.com/song'), isNull);
      expect(calls, 0);
      expect(
        await service.enrichFromLink('https://open.spotify.com/track/abc'),
        isNull,
      );
    });
  });
}
