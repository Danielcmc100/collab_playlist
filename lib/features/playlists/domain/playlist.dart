import 'package:cloud_firestore/cloud_firestore.dart';

/// Membro de uma [Playlist] colaborativa.
///
/// Modelo imutavel armazenado no Firestore dentro do mapa `members`
/// como `<uid, {name, photo}>`.
class PlaylistMember {
  const PlaylistMember({
    required this.name,
    this.photoUrl,
  });

  /// Cria um [PlaylistMember] a partir do mapa armazenado no Firestore.
  factory PlaylistMember.fromMap(Map<String, dynamic> map) {
    return PlaylistMember(
      name: (map['name'] as String?) ?? '',
      photoUrl: map['photo'] as String?,
    );
  }

  final String name;
  final String? photoUrl;

  /// Serializa para o formato armazenado no Firestore (`{name, photo}`).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'photo': photoUrl,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlaylistMember &&
        other.name == name &&
        other.photoUrl == photoUrl;
  }

  @override
  int get hashCode => Object.hash(name, photoUrl);

  @override
  String toString() => 'PlaylistMember(name: $name, photoUrl: $photoUrl)';
}

/// Playlist colaborativa.
///
/// Modelo imutavel desacoplado do Firestore. Use [Playlist.fromFirestore]
/// para mapear um documento e [toFirestore] para serializar.
///
/// O repositorio pode usar `withConverter`:
/// ```dart
/// collection.withConverter<Playlist>(
///   fromFirestore: (snap, _) => Playlist.fromFirestore(snap),
///   toFirestore: (p, _) => p.toFirestore(),
/// );
/// ```
class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.code,
    required this.memberIds,
    required this.members,
    required this.createdAt,
  });

  /// Mapeia um documento do Firestore para uma [Playlist].
  ///
  /// `createdAt` e armazenado como [Timestamp]; converte para [DateTime].
  /// Defensivamente trata documento sem dados ou campos ausentes.
  factory Playlist.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};

    // memberIds armazenado como array<string>.
    final rawMemberIds = data['memberIds'] as List<dynamic>?;
    final memberIds = rawMemberIds == null
        ? <String>[]
        : rawMemberIds.map((e) => e as String).toList();

    // members armazenado como map<uid, {name, photo}>.
    final rawMembers = data['members'] as Map<String, dynamic>?;
    final members = <String, PlaylistMember>{};
    if (rawMembers != null) {
      rawMembers.forEach((uid, value) {
        members[uid] = PlaylistMember.fromMap(
          Map<String, dynamic>.from(value as Map),
        );
      });
    }

    // createdAt armazenado como Timestamp; null vira epoch defensivamente.
    final rawCreatedAt = data['createdAt'] as Timestamp?;
    final createdAt = rawCreatedAt != null
        ? rawCreatedAt.toDate()
        : DateTime.fromMillisecondsSinceEpoch(0);

    return Playlist(
      id: doc.id,
      name: (data['name'] as String?) ?? '',
      ownerId: (data['ownerId'] as String?) ?? '',
      code: (data['code'] as String?) ?? '',
      memberIds: memberIds,
      members: members,
      createdAt: createdAt,
    );
  }

  final String id;
  final String name;
  final String ownerId;

  /// Codigo de 6 caracteres `[A-Z0-9]` unico para entrar na playlist.
  final String code;
  final List<String> memberIds;
  final Map<String, PlaylistMember> members;
  final DateTime createdAt;

  /// Serializa para o formato armazenado no Firestore.
  ///
  /// Nao inclui `id` (e a chave do documento). `createdAt` vira [Timestamp]
  /// para que o round-trip seja testavel.
  Map<String, dynamic> toFirestore() {
    return <String, dynamic>{
      'name': name,
      'ownerId': ownerId,
      'code': code,
      'memberIds': memberIds,
      'members': members.map(
        (uid, member) => MapEntry(uid, member.toMap()),
      ),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  Playlist copyWith({
    String? id,
    String? name,
    String? ownerId,
    String? code,
    List<String>? memberIds,
    Map<String, PlaylistMember>? members,
    DateTime? createdAt,
  }) {
    return Playlist(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerId: ownerId ?? this.ownerId,
      code: code ?? this.code,
      memberIds: memberIds ?? this.memberIds,
      members: members ?? this.members,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Playlist &&
        other.id == id &&
        other.name == name &&
        other.ownerId == ownerId &&
        other.code == code &&
        _listEquals(other.memberIds, memberIds) &&
        _mapEquals(other.members, members) &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        ownerId,
        code,
        Object.hashAll(memberIds),
        Object.hashAllUnordered(
          members.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        createdAt,
      );

  @override
  String toString() =>
      'Playlist(id: $id, name: $name, ownerId: $ownerId, code: $code, '
      'memberIds: $memberIds, members: $members, createdAt: $createdAt)';
}

/// Compara duas listas por igualdade de elementos na mesma ordem.
bool _listEquals(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Compara dois mapas por igualdade de chaves e valores.
bool _mapEquals(
  Map<String, PlaylistMember> a,
  Map<String, PlaylistMember> b,
) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (!b.containsKey(entry.key) || b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}
