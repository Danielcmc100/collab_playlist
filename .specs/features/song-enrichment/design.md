# Design — Song Enrichment

## Visão geral

Uma camada fina de **metadados** sobre o fluxo de adicionar música já existente. Nenhuma
mudança de arquitetura: segue Riverpod + repositório + Firestore (ver ARCHITECTURE.md).
Adiciona um **serviço de rede** (HTTP) e um campo `coverUrl` no modelo.

```
AddSongForm (UI)
  ├─ busca por nome ─┐
  │                  ▼
  │           MetadataService.searchByName(q)  ──HTTP──▶ iTunes Search API
  │                  │ List<TrackMetadata>
  │   pick ◀─────────┘ → preenche controllers + _coverUrl
  │
  └─ colar link + "Buscar dados" ─┐
                                  ▼
              MetadataService.enrichFromLink(url) ──HTTP──▶ Spotify/YouTube oEmbed
                                  │ TrackMetadata?
                  preenche ◀──────┘

SongRepository.add(..., coverUrl)  ──▶ Firestore  ──stream──▶  SongsList (mostra capa)
```

## Componentes

### 1. `TrackMetadata` (domínio) — novo

`lib/features/songs/domain/track_metadata.dart`

```dart
class TrackMetadata {
  final String title;
  final String? artist;
  final String? coverUrl;
  final String? link;
  final SongProvider provider;
}
```

Objeto de transporte entre serviço e UI. Imutável. **Não** vai pro Firestore (é a UI que
copia os campos pro form e o repositório persiste `Song`).

### 2. `MetadataService` (data) — novo

`lib/features/songs/data/metadata_service.dart`

```dart
class MetadataService {
  MetadataService({http.Client? client});

  /// iTunes Search API. Vazio em erro/0 resultados (UI decide a mensagem).
  Future<List<TrackMetadata>> searchByName(String query);

  /// oEmbed por provider do link. null quando provider=other ou falha.
  Future<TrackMetadata?> enrichFromLink(String url);
}
```

- `http.Client` injetável → testável com `MockClient`.
- `searchByName`: GET iTunes, parse `results[]` → `TrackMetadata` (provider = `other`, pois é
  link Apple Music; capa = `artworkUrl100` com `100x100bb`→`300x300bb`).
- `enrichFromLink`: usa `providerFromUrl(url)` (reuso) → Spotify/YouTube oEmbed; mapeia campos.
  YouTube `author_name` → `artist`. Spotify → `artist` fica null.
- Sem `coverUrl`/falha de rede: trata exceção e retorna vazio/null (UI avisa).

### 3. Provider Riverpod

Em `song_providers.dart`:

```dart
final metadataServiceProvider = Provider((ref) => MetadataService());
```

### 4. `Song` + `coverUrl` (domínio) — alteração

`lib/features/songs/domain/song.dart`: adicionar `final String? coverUrl;` em construtor,
`copyWith`, `fromFirestore` (`data['coverUrl'] as String?`), `toFirestore` (`'coverUrl': coverUrl`),
`==`/`hashCode`. Campo opcional → docs antigos (sem o campo) continuam válidos (null).

### 5. `SongRepository.add` — alteração

Aceitar `String? coverUrl` e repassar ao `Song`. Demais métodos inalterados.

### 6. `AddSongForm` — alteração (maior peça de UI)

- Novo campo "Buscar música" no topo + botão/disparo → chama `searchByName`; mostra lista de
  resultados (capa miniatura + título + artista). Tocar → preenche controllers + `_coverUrl` +
  `_linkController`.
- Campo Link ganha botão "Buscar dados" → `enrichFromLink`; preenche título/capa (e artista se vazio).
- Estado novo: `String? _coverUrl`, `bool _searching`, `List<TrackMetadata> _results`.
- `_submit` passa `coverUrl: _coverUrl` pro repositório; limpa no reset.
- Autofill não trava edição manual (controllers continuam editáveis).

### 7. `SongsList` — alteração

`leading`: se `song.coverUrl != null` → `Image.network(coverUrl, errorBuilder: → ícone)` num
quadrado ~40px com `borderRadius`; senão `Icon(_providerIcon(...))` (atual).

### 8. `pubspec.yaml` — dep

Adicionar `http: ^1.x` (verificar versão estável compatível no pub.get).

## Firestore Rules

`coverUrl` é só mais um campo string no doc de song; as rules atuais de `songs/{sid}` não
fazem validação de schema (ver firestore.rules:36). **Sem mudança de rules.**

## Decisões de design

- **Sem parsing do título do YouTube** ("Artista - Música"): frágil; guardamos cru (spec edge).
- **Capa = URL externa** (CDN iTunes/Spotify/YouTube), não baixamos/hospedamos.
- **Falha de rede nunca bloqueia** o fluxo manual — enriquecimento é aditivo.
- **Web/CORS**: aceitamos degradação no Chrome dev para oEmbed; alvo é Android.

## Riscos

| Risco | Mitigação |
| --- | --- |
| CORS bloqueia oEmbed na web | Falha graciosa; alvo Android sem CORS; iTunes tem CORS |
| iTunes Search sem resultado pt-BR ideal | `limit=15`, usuário escolhe; manual sempre disponível |
| `Image.network` quebrar layout | `errorBuilder`/`loadingBuilder` → fallback ícone |
