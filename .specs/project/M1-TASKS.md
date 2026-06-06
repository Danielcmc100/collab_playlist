# M1 Tasks — Fundação & Sync ao Vivo

**Arquitetura:** `.specs/project/ARCHITECTURE.md`
**Specs:** `.specs/features/{auth,playlists,songs}/spec.md`
**Testing:** `.specs/codebase/TESTING.md`
**Status:** Draft

---

## Execution Plan

```
Phase 0 — Scaffold (Sequential)
  T1 → T2 → T3

Phase 1 — Auth (após T3)
  T4 ─┐
      ├→ T6 → T7 → T8        (T4,T5 [P])
  T5 ─┘

Phase 2 — Playlists (após T8)
  T9  [P] ┐
  T10 [P] ┼→ T11 → T12 → ┬→ T13 [P]
          │              ├→ T14 [P]
          │              └→ T15 [P]

Phase 3 — Songs (após T12)
  T16 [P] ┐
  T17 [P] ┼→ T18 → T19 → ┬→ T20 [P]
          │              └→ T21 [P]

Phase 4 — Security & E2E (após T15 e T21)
  T22 → T23
```

`[P]` = pode rodar em paralelo (via sub-agents). Todos os testes são parallel-safe (TESTING.md).

---

## Phase 0 — Scaffold

### T1: Criar projeto Flutter + estrutura + deps
**What:** `flutter create` (android,web), pastas feature-first, deps, analysis_options.
**Where:** raiz do projeto, `lib/`, `pubspec.yaml`, `analysis_options.yaml`.
**Depends on:** None · **Requirement:** scaffold (M1)
**Done when:**
- [ ] `flutter create --platforms=android,web --org com.collabsetlists .` rodou
- [ ] Deps add: `firebase_core firebase_auth cloud_firestore google_sign_in flutter_riverpod url_launcher go_router`; dev: `flutter_test fake_cloud_firestore mocktail`
- [ ] Pastas: `lib/core/{firebase,router,theme,utils}`, `lib/features/{auth,playlists,songs}/{domain,data,application,presentation}`
- [ ] Gate: `flutter analyze` sem erros
**Tests:** none · **Gate:** build
**Verify:** `flutter run -d chrome` mostra app default. **Commit:** `chore: scaffold flutter project (android,web)`

### T2: Conectar Firebase (Firestore + Auth)
**What:** projeto Firebase + `flutterfire configure` + init no app.
**Where:** `lib/core/firebase/firebase_options.dart` (gerado), `lib/main.dart`.
**Depends on:** T1 · **Requirement:** scaffold
**Done when:**
- [ ] Projeto Firebase criado; Auth(Google) e Firestore habilitados no console
- [ ] `flutterfire configure` gerou `firebase_options.dart` pra android+web
- [ ] `main()` faz `WidgetsFlutterBinding.ensureInitialized()` + `Firebase.initializeApp(...)`
- [ ] App envolto em `ProviderScope`
- [ ] Gate: `flutter analyze` ok; app sobe no Chrome sem erro de init
**Tests:** none · **Gate:** run
**Verify:** `flutter run -d chrome` sobe sem exceção de Firebase. **Commit:** `chore: wire firebase core (firestore+auth)`

### T3: Core — tema, router, app shell
**What:** tema base, `go_router` esqueleto (login/home/playlist), `MaterialApp.router`.
**Where:** `lib/core/theme/`, `lib/core/router/app_router.dart`, `lib/app.dart`.
**Depends on:** T2 · **Requirement:** scaffold
**Done when:**
- [ ] `go_router` com rotas `/login`, `/` (home), `/playlist/:id`
- [ ] Tema (cores/typography) aplicado
- [ ] `App` widget consumido por `main.dart`
- [ ] Gate: `flutter analyze` ok; navegação manual entre rotas placeholder funciona
**Tests:** none · **Gate:** run
**Verify:** navegar entre rotas placeholder no Chrome. **Commit:** `feat(core): theme + router shell`

---

## Phase 1 — Auth

### T4: Modelo AppUser [P]
**What:** modelo imutável `AppUser` (uid, name, photo, email).
**Where:** `lib/features/auth/domain/app_user.dart` + `test/features/auth/app_user_test.dart`.
**Depends on:** T3 · **Requirement:** AUTH-03
**Done when:**
- [ ] `AppUser` com `fromFirebaseUser`, `==`/`hashCode`
- [ ] Unit test cobre mapeamento e igualdade
- [ ] Gate: `flutter analyze && flutter test test/features/auth/app_user_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(auth): AppUser model`

### T5: AuthRepository (split Android/Web) [P]
**What:** repo de auth: `authStateChanges`, `signInWithGoogle` (kIsWeb popup vs google_sign_in), `signOut`.
**Where:** `lib/features/auth/data/auth_repository.dart` + `test/features/auth/auth_repository_test.dart`.
**Depends on:** T3 · **Requirement:** AUTH-01, AUTH-02, AUTH-04
**Done when:**
- [ ] Interface + impl com split `kIsWeb`
- [ ] `authStateChanges()` mapeia `User?`→`AppUser?`
- [ ] Unit test com mocktail (fake FirebaseAuth) cobre stream + signOut
- [ ] Gate: `flutter analyze && flutter test test/features/auth/auth_repository_test.dart`
- [ ] Test count: ≥3 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(auth): google sign-in repository (web+android)`

### T6: Providers de auth
**What:** `authRepositoryProvider`, `authStateProvider` (StreamProvider de AppUser?).
**Where:** `lib/features/auth/application/auth_providers.dart` + test.
**Depends on:** T4, T5 · **Requirement:** AUTH-03
**Done when:**
- [ ] `authStateProvider` expõe usuário atual reativo
- [ ] Unit test com `ProviderContainer` + override do repo (fake)
- [ ] Gate: `flutter analyze && flutter test test/features/auth/auth_providers_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(auth): riverpod auth providers`

### T7: Tela de login
**What:** `LoginScreen` com botão "Entrar com Google", loading e erro.
**Where:** `lib/features/auth/presentation/login_screen.dart` + widget test.
**Depends on:** T6 · **Requirement:** AUTH-01
**Done when:**
- [ ] Botão chama `signInWithGoogle`; mostra loading; erro em SnackBar
- [ ] Widget test: tap dispara método (repo fake), estado de loading aparece
- [ ] Gate: `flutter analyze && flutter test test/features/auth/login_screen_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(auth): login screen`

### T8: Auth gate no router
**What:** redirect do `go_router` por estado de auth (deslogado→/login, logado→/).
**Where:** `lib/core/router/app_router.dart` (modify) + test.
**Depends on:** T7 · **Requirement:** AUTH-02
**Done when:**
- [ ] `redirect` lê `authStateProvider`; splash enquanto carrega
- [ ] Logout volta pra /login; sessão persistida abre direto em /
- [ ] Widget/unit test do redirect com estados fake
- [ ] Gate: `flutter analyze && flutter test test/core/router_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(auth): router auth gate`

---

## Phase 2 — Playlists

### T9: Modelo Playlist + converter [P]
**What:** `Playlist` imutável + `withConverter` (to/from Firestore).
**Where:** `lib/features/playlists/domain/playlist.dart` + test.
**Depends on:** T8 · **Requirement:** PLST-01
**Done when:**
- [ ] Campos: id,name,ownerId,code,memberIds,members,createdAt
- [ ] Converter round-trip testado
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/playlist_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(playlists): Playlist model + converter`

### T10: Util gerador de código [P]
**What:** `generateInviteCode()` 6 chars [A-Z0-9].
**Where:** `lib/core/utils/invite_code.dart` + test.
**Depends on:** T8 · **Requirement:** PLST-01
**Done when:**
- [ ] Gera string de 6 chars do alfabeto definido
- [ ] Test: comprimento, charset, variabilidade
- [ ] Gate: `flutter analyze && flutter test test/core/invite_code_test.dart`
- [ ] Test count: ≥3 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(core): invite code generator`

### T11: PlaylistRepository
**What:** create(code único via transação), watchMyPlaylists, watchPlaylist, joinByCode, leave, removeMember, delete.
**Where:** `lib/features/playlists/data/playlist_repository.dart` + test (fake_cloud_firestore).
**Depends on:** T9, T10 · **Requirement:** PLST-01,02,03,05
**Done when:**
- [ ] Todos os métodos implementados; `delete` apaga subcoleção songs em batch
- [ ] `joinByCode` idempotente (já-membro não duplica); código inválido lança erro tratável
- [ ] Unit tests com `FakeFirebaseFirestore` cobrindo create/join/leave/delete/erro
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/playlist_repository_test.dart`
- [ ] Test count: ≥6 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(playlists): firestore repository`

### T12: Providers de playlists
**What:** `playlistRepositoryProvider`, `myPlaylistsProvider` (stream), `playlistProvider.family(id)`.
**Where:** `lib/features/playlists/application/playlist_providers.dart` + test.
**Depends on:** T11 · **Requirement:** PLST-02
**Done when:**
- [ ] Streams expostos; usam uid do `authStateProvider`
- [ ] Unit test com fake repo/firestore
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/playlist_providers_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(playlists): riverpod providers`

### T13: Tela lista de playlists + criar [P]
**What:** `PlaylistsScreen` (stream ao vivo, estado vazio) + dialog criar.
**Where:** `lib/features/playlists/presentation/playlists_screen.dart` + widget test.
**Depends on:** T12 · **Requirement:** PLST-01, PLST-02
**Done when:**
- [ ] Lista renderiza via `myPlaylistsProvider`; estado vazio com CTA
- [ ] Dialog cria com validação de nome
- [ ] Widget test: lista renderiza itens (provider override) + valida nome vazio
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/playlists_screen_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(playlists): list + create screen`

### T14: Entrar por código [P]
**What:** dialog/tela "entrar por código" chamando `joinByCode`.
**Where:** `lib/features/playlists/presentation/join_dialog.dart` + widget test.
**Depends on:** T12 · **Requirement:** PLST-03
**Done when:**
- [ ] Input de código; sucesso abre playlist; erro mostra "código inválido"
- [ ] Widget test: código inválido mostra erro (repo fake)
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/join_dialog_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(playlists): join by code`

### T15: Tela detalhe + membros [P]
**What:** `PlaylistDetailScreen` (nome, código copiável, membros, ações sair/expulsar/deletar).
**Where:** `lib/features/playlists/presentation/playlist_detail_screen.dart` + widget test.
**Depends on:** T12 · **Requirement:** PLST-04, PLST-05
**Done when:**
- [ ] Mostra membros via stream; dono destacado; copiar código
- [ ] Ações: membro sai / dono expulsa / dono deleta (dono não pode sair)
- [ ] Widget test: render membros + botão deletar só pro dono
- [ ] Gate: `flutter analyze && flutter test test/features/playlists/playlist_detail_screen_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(playlists): detail + members`

---

## Phase 3 — Songs

### T16: Modelo Song + converter [P]
**What:** `Song` imutável + converter.
**Where:** `lib/features/songs/domain/song.dart` + test.
**Depends on:** T12 · **Requirement:** SONG-01
**Done when:**
- [ ] Campos: id,title,artist,genre,link,provider,addedBy,order,createdAt
- [ ] Converter round-trip testado
- [ ] Gate: `flutter analyze && flutter test test/features/songs/song_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(songs): Song model + converter`

### T17: Util provider-from-url [P]
**What:** `providerFromUrl(url)` → spotify/youtube/other.
**Where:** `lib/core/utils/link_provider.dart` + test.
**Depends on:** T12 · **Requirement:** SONG-05
**Done when:**
- [ ] Detecta spotify/youtube/youtu.be/outros
- [ ] Test cobre os 3 casos + null/vazio
- [ ] Gate: `flutter analyze && flutter test test/core/link_provider_test.dart`
- [ ] Test count: ≥4 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(core): link provider detection`

### T18: SongRepository
**What:** watchSongs(orderBy order), add(detecta provider), remove, reorder.
**Where:** `lib/features/songs/data/song_repository.dart` + test (fake_cloud_firestore).
**Depends on:** T16, T17 · **Requirement:** SONG-01,02,03,04
**Done when:**
- [ ] Métodos implementados na subcoleção `playlists/{id}/songs`
- [ ] `add` calcula `order` (fim da lista); `reorder` atualiza só o item movido
- [ ] Unit tests com FakeFirebaseFirestore: add/watch/remove/reorder
- [ ] Gate: `flutter analyze && flutter test test/features/songs/song_repository_test.dart`
- [ ] Test count: ≥5 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(songs): firestore repository`

### T19: Providers de songs
**What:** `songRepositoryProvider`, `songsProvider.family(playlistId)` (stream).
**Where:** `lib/features/songs/application/song_providers.dart` + test.
**Depends on:** T18 · **Requirement:** SONG-02
**Done when:**
- [ ] Stream de músicas por playlist
- [ ] Unit test com fake
- [ ] Gate: `flutter analyze && flutter test test/features/songs/song_providers_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** unit · **Gate:** quick · **Commit:** `feat(songs): riverpod providers`

### T20: Form adicionar música [P]
**What:** form com título/artista/link + chips de gênero (lista fixa + "Outro").
**Where:** `lib/features/songs/presentation/add_song_form.dart` + widget test.
**Depends on:** T19 · **Requirement:** SONG-01
**Done when:**
- [ ] Chips de gênero fixos + campo livre via "Outro"; valida título não vazio
- [ ] Submit chama `add` com provider detectado
- [ ] Widget test: valida título vazio + seleção de gênero
- [ ] Gate: `flutter analyze && flutter test test/features/songs/add_song_form_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(songs): add song form`

### T21: Lista de músicas ao vivo (drag-drop + link) [P]
**What:** `SongsList` com `ReorderableListView`, estado vazio, abrir link (`url_launcher`), quem adicionou.
**Where:** `lib/features/songs/presentation/songs_list.dart` + widget test.
**Depends on:** T19 · **Requirement:** SONG-02, SONG-03, SONG-04, SONG-05
**Done when:**
- [ ] Render via `songsProvider`; reorder chama `reorder`; remover chama `remove`
- [ ] Item mostra ícone provider + addedBy; tap abre link externo
- [ ] Widget test: render lista + reorder dispara callback (provider override)
- [ ] Gate: `flutter analyze && flutter test test/features/songs/songs_list_test.dart`
- [ ] Test count: ≥2 pass
**Tests:** widget · **Gate:** quick · **Commit:** `feat(songs): live reorderable list`

---

## Phase 4 — Security & E2E

### T22: Regras + índices Firestore
**What:** `firestore.rules` (membro lê/escreve, só dono deleta) + `firestore.indexes.json` (memberIds arrayContains).
**Where:** `firestore.rules`, `firestore.indexes.json`, `firebase.json`.
**Depends on:** T15, T21 · **Requirement:** PLST-06
**Done when:**
- [ ] Regras conforme ARCHITECTURE.md; deploy `firebase deploy --only firestore`
- [ ] Não-membro não lê/escreve; não-dono não deleta (testado manual no console/emulator)
- [ ] Gate: `flutter analyze` ok
**Tests:** none · **Gate:** build · **Commit:** `feat(security): firestore rules + indexes`

### T23: Verificação E2E ao vivo
**What:** validar sync real-time entre 2 sessões no Chrome.
**Where:** manual.
**Depends on:** T22 · **Requirement:** SONG-02, PLST-02 (success criteria)
**Done when:**
- [ ] 2 janelas Chrome (2 contas): criar playlist, entrar por código, add música → aparece <2s na outra
- [ ] Reorder e remover refletem ao vivo; link abre externo
- [ ] Gate full: `flutter analyze && flutter test` (suite inteira verde)
- [ ] `flutter build apk --debug` compila pro Android
**Tests:** none (manual) · **Gate:** full+build · **Commit:** `chore: M1 e2e verification`

---

## Validação Pré-Aprovação

### Check 1 — Granularidade
Todas as 23 tasks = 1 modelo / 1 repo / 1 util / 1 tela / 1 config. ✅ Granular. (Repos agregam métodos coesos do mesmo arquivo = OK.)

### Check 2 — Diagrama × Definição
| Task | Depends on (corpo) | Diagrama | Status |
| --- | --- | --- | --- |
| T1 | None | raiz | ✅ |
| T2 | T1 | T1→T2 | ✅ |
| T3 | T2 | T2→T3 | ✅ |
| T4 | T3 | T3→T4 [P] | ✅ |
| T5 | T3 | T3→T5 [P] | ✅ |
| T6 | T4,T5 | T4,T5→T6 | ✅ |
| T7 | T6 | T6→T7 | ✅ |
| T8 | T7 | T7→T8 | ✅ |
| T9 | T8 | T8→T9 [P] | ✅ |
| T10 | T8 | T8→T10 [P] | ✅ |
| T11 | T9,T10 | T9,T10→T11 | ✅ |
| T12 | T11 | T11→T12 | ✅ |
| T13 | T12 | T12→T13 [P] | ✅ |
| T14 | T12 | T12→T14 [P] | ✅ |
| T15 | T12 | T12→T15 [P] | ✅ |
| T16 | T12 | T12→T16 [P] | ✅ |
| T17 | T12 | T12→T17 [P] | ✅ |
| T18 | T16,T17 | T16,T17→T18 | ✅ |
| T19 | T18 | T18→T19 | ✅ |
| T20 | T19 | T19→T20 [P] | ✅ |
| T21 | T19 | T19→T21 [P] | ✅ |
| T22 | T15,T21 | →T22 | ✅ |
| T23 | T22 | T22→T23 | ✅ |
Tasks `[P]` no mesmo grupo não dependem entre si. ✅

### Check 3 — Co-locação de testes
| Task | Layer | Matriz exige | Task diz | Status |
| --- | --- | --- | --- | --- |
| T1–T3 | core/firebase/router | none | none | ✅ |
| T4,T9,T16 | domain | unit | unit | ✅ |
| T10,T17 | utils | unit | unit | ✅ |
| T5,T11,T18 | data (repo) | unit | unit | ✅ |
| T6,T12,T19 | application | unit | unit | ✅ |
| T7,T8,T13,T14,T15,T20,T21 | presentation (telas-chave) | widget | widget | ✅ |
| T22 | rules/config | none | none | ✅ |
| T23 | e2e manual | none | none | ✅ |
Nenhuma violação. ✅

---

## Progresso
0/23 completas. Atualizar status + traceability conforme execução.
