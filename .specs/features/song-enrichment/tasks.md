# Tasks — Song Enrichment

Gate por task: `flutter analyze` limpo + testes da task verdes. Commits atômicos por task.
`[P]` = paralelizável (sem dependência mútua de arquivo).

| ID | Task | Arquivos | Depends | Reuses | Done when | Tests | SENR |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **T1 ✅** | Adicionar dep `http` | `pubspec.yaml` | — | — | `flutter pub get` resolve; `http` importável | build | — |
| **T2 ✅** [P] | Domínio `TrackMetadata` | `lib/features/songs/domain/track_metadata.dart` (novo) | — | `SongProvider` | classe imutável c/ title/artist/coverUrl/link/provider + `==`/hashCode | unit (constr/igualdade) | SENR-02 |
| **T3 ✅** [P] | `Song.coverUrl` | `lib/features/songs/domain/song.dart` + `test/.../song_test.dart` | — | — | campo em constr, copyWith, from/toFirestore, ==/hashCode; round-trip preserva coverUrl | unit serialização | SENR-05 |
| **T4 ✅** | `SongRepository.add(coverUrl)` | `lib/features/songs/data/song_repository.dart` | T3 | `add()` | param opcional repassado ao `Song`; chamadas existentes seguem válidas | (cobre via T8 manual) | SENR-05 |
| **T5 ✅** | `MetadataService.searchByName` (iTunes) | `lib/features/songs/data/metadata_service.dart` (novo) | T1,T2 | — | GET iTunes, parse `results[]`→`List<TrackMetadata>`; capa 300x300; erro→`[]` | unit c/ `MockClient` (json fixo) | SENR-01 |
| **T6 ✅** | `MetadataService.enrichFromLink` (oEmbed) | `lib/features/songs/data/metadata_service.dart` | T5 | `providerFromUrl` | Spotify/YouTube oEmbed→`TrackMetadata`; other/erro→null; YouTube author→artist | unit c/ `MockClient` (spotify+youtube+other) | SENR-03 |
| **T7 ✅** | `metadataServiceProvider` | `lib/features/songs/application/song_providers.dart` | T5,T6 | padrão de provider | provider exposto e injetável | — | SENR-01 |
| **T8 ✅** | AddSongForm: busca por nome + autofill+lock | `lib/features/songs/presentation/add_song_form.dart` | T2,T4,T7 | form atual | campo busca → resultados (capa+título+artista); tap preenche e **trava** título/artista/capa; "inserir manual"/sem resultado libera campos; submit envia coverUrl | widget (opcional) | SENR-01,02 |
| **T9 ✅** | AddSongForm: enriquecer por link (auto/blur) | `lib/features/songs/presentation/add_song_form.dart` | T6,T7,T8 | campo Link | **onSubmitted/blur** do link → `enrichFromLink`; preenche título/capa (e artista se vazio) quando sem seleção; falha silenciosa | — | SENR-03 |
| **T10 ✅** [P] | SongsList: capa c/ fallback | `lib/features/songs/presentation/songs_list.dart` | T3 | `_providerIcon` | leading mostra `Image.network(coverUrl)` c/ `errorBuilder`→ícone; sem coverUrl→ícone | — | SENR-04 |
| **T11 ✅** | Tests MetadataService | `test/features/songs/metadata_service_test.dart` (novo) | T5,T6 | TESTING.md | parse iTunes + oEmbed spotify/youtube/other + erros | unit | SENR-01,03 |
| **T12 ✅** | Atualizar STATE + songs/spec out-of-scope | `.specs/project/STATE.md`, `.specs/features/songs/spec.md` | T8,T9,T10 | — | decisão de reversão registrada; deferred idea anotada | — | — |

## Ordem sugerida

1. T1 → (T2 ∥ T3) → T4
2. T5 → T6 → T7
3. (T8 → T9) ∥ T10
4. T11 → T12

## Paralelização

- **Onda A** (após T1): T2, T3 em paralelo.
- **Onda B**: T10 paralelo ao bloco T8/T9 (arquivos distintos).
- T5/T6 mesmo arquivo → sequenciais.

## Gate global (antes de fechar a feature)

- `flutter analyze` sem warnings.
- `flutter test` verde (suíte atual 71 + novos).
- `flutter build web` compila.
