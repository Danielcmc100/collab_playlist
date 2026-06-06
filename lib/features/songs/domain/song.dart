import 'package:cloud_firestore/cloud_firestore.dart';

/// Provedor de origem do link da musica.
///
/// Quando nao ha link, o provider deve ser armazenado como [SongProvider.other].
enum SongProvider {
  spotify,
  youtube,
  other;

  /// Serializa para string (`name`).
  String toValue() => name;

  /// Faz o parse a partir de uma string, com fallback para [SongProvider.other]
  /// quando o valor for nulo ou desconhecido.
  static SongProvider fromValue(Object? value) {
    if (value is String) {
      for (final provider in SongProvider.values) {
        if (provider.name == value) return provider;
      }
    }
    return SongProvider.other;
  }
}

/// Autor que adicionou a musica.
class SongAuthor {
  const SongAuthor({required this.uid, this.name, this.photoUrl});

  final String uid;
  final String? name;
  final String? photoUrl;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'uid': uid,
    'name': name,
    'photo': photoUrl,
  };

  factory SongAuthor.fromMap(Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return SongAuthor(
      uid: (data['uid'] as String?) ?? '',
      name: data['name'] as String?,
      photoUrl: data['photo'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SongAuthor &&
          runtimeType == other.runtimeType &&
          uid == other.uid &&
          name == other.name &&
          photoUrl == other.photoUrl;

  @override
  int get hashCode => Object.hash(uid, name, photoUrl);
}

/// Modelo imutavel de uma musica em uma playlist.
///
/// Subcolecao: `playlists/{playlistId}/songs/{songId}`.
class Song {
  const Song({
    required this.id,
    required this.title,
    this.artist,
    required this.genre,
    this.link,
    this.coverUrl,
    required this.provider,
    required this.addedBy,
    required this.order,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String? artist;
  final String genre;
  final String? link;

  /// URL da capa (CDN externa), quando enriquecida. Docs antigos = `null`.
  final String? coverUrl;
  final SongProvider provider;
  final SongAuthor addedBy;
  final double order;
  final DateTime createdAt;

  Song copyWith({
    String? id,
    String? title,
    String? artist,
    String? genre,
    String? link,
    String? coverUrl,
    SongProvider? provider,
    SongAuthor? addedBy,
    double? order,
    DateTime? createdAt,
  }) {
    return Song(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      genre: genre ?? this.genre,
      link: link ?? this.link,
      coverUrl: coverUrl ?? this.coverUrl,
      provider: provider ?? this.provider,
      addedBy: addedBy ?? this.addedBy,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Constroi a partir de um snapshot do Firestore (doc.id + data).
  factory Song.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};

    final rawCreatedAt = data['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);

    final rawOrder = data['order'];
    final order = rawOrder is num ? rawOrder.toDouble() : 0.0;

    return Song(
      id: doc.id,
      title: (data['title'] as String?) ?? '',
      artist: data['artist'] as String?,
      genre: (data['genre'] as String?) ?? '',
      link: data['link'] as String?,
      coverUrl: data['coverUrl'] as String?,
      provider: SongProvider.fromValue(data['provider']),
      addedBy: SongAuthor.fromMap(data['addedBy'] as Map<String, dynamic>?),
      order: order,
      createdAt: createdAt,
    );
  }

  /// Serializa para Firestore. Exclui o [id] (que e o id do documento).
  Map<String, dynamic> toFirestore() => <String, dynamic>{
    'title': title,
    'artist': artist,
    'genre': genre,
    'link': link,
    'coverUrl': coverUrl,
    'provider': provider.toValue(),
    'addedBy': addedBy.toMap(),
    'order': order,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Song &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          artist == other.artist &&
          genre == other.genre &&
          link == other.link &&
          coverUrl == other.coverUrl &&
          provider == other.provider &&
          addedBy == other.addedBy &&
          order == other.order &&
          createdAt == other.createdAt;

  @override
  int get hashCode => Object.hash(
    id,
    title,
    artist,
    genre,
    link,
    coverUrl,
    provider,
    addedBy,
    order,
    createdAt,
  );
}
