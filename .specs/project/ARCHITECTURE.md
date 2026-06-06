# M1 Architecture — Collab Setlists

**Cobre as features:** Auth (`AUTH-*`), Playlists (`PLST-*`), Songs (`SONG-*`)
**Specs:** `.specs/features/{auth,playlists,songs}/spec.md`
**Status:** Draft

---

## Plataformas & Constraint Crítica

- **Alvo:** Android. **Dev surface no Linux:** Web (Chrome) — `flutter run -d chrome`.
- **Sem Linux desktop nativo:** `cloud_firestore` e `google_sign_in` não suportam Linux nativo (research 2026-06-05). Firestore + Auth são **oficiais e completos no Web e Android**, então o código roda igual nas duas; o Linux desktop fica fora do `flutter create` (apenas `android,web`).
- Implicação: **Auth precisa de split por plataforma** (ver abaixo). Resto do app é idêntico nas duas.

```mermaid
graph TD
    UI[Widgets / Telas] --> CTRL[Riverpod Providers/Notifiers]
    CTRL --> REPO[Repositories]
    REPO --> FS[(Cloud Firestore)]
    CTRL --> AUTHR[AuthRepository]
    AUTHR -->|Android| GSI[google_sign_in + credential]
    AUTHR -->|Web| POPUP[FirebaseAuth.signInWithPopup]
    GSI --> FA[Firebase Auth]
    POPUP --> FA
    FS -->|snapshots streams| CTRL
```

---

## Camadas (layering)

| Camada | Responsa | Pasta |
| --- | --- | --- |
| UI | Telas e widgets, consomem providers | `lib/features/<f>/presentation/` |
| State | Riverpod providers/notifiers, mapeiam streams→UI | `lib/features/<f>/application/` |
| Domain | Modelos imutáveis + interfaces de repo | `lib/features/<f>/domain/` |
| Data | Repositories falando com Firestore/Auth | `lib/features/<f>/data/` |
| Core | Firebase init, router, tema, utils | `lib/core/` |

Padrão: **feature-first** (`auth`, `playlists`, `songs`) + `core` compartilhado. Repos expõem `Stream<T>` (Firestore snapshots) e `Future` pras escritas.

---

## Data Model (Firestore)

```
playlists/{playlistId}
  name: string                      # ≤80 chars, não vazio
  ownerId: string                   # uid do dono
  code: string                      # 6 chars [A-Z0-9], único
  memberIds: array<string>          # pra query arrayContains
  members: map<uid, {name, photo}>  # exibir lista sem N lookups
  createdAt: timestamp

  songs/{songId}                    # subcoleção
    title: string                   # ≤120 chars, não vazio
    artist: string                  # opcional
    genre: string                   # da lista fixa ou livre
    link: string|null               # URL Spotify/YouTube/outro
    provider: 'spotify'|'youtube'|'other'|null
    addedBy: {uid, name, photo}
    order: number                   # pra drag-drop
    createdAt: timestamp
```

**Decisões de modelagem:**
- `memberIds` (array) separado de `members` (map): array habilita query `where('memberIds', arrayContains: uid)`; map dá nome/foto sem ler N docs de usuário.
- `code` único: gerar 6 chars e checar via query numa **transação/retry** (colisão → regenera). Sem coleção de índice separada no v1 (volume baixo).
- `songs` como **subcoleção**: stream barato por playlist (`playlists/{id}/songs`), delete da playlist some com elas via batch.
- `order`: float pra inserir entre dois itens sem reescrever todos (ex.: média dos vizinhos). Reorder = atualiza só o item movido.

---

## Componentes-chave

### core/firebase
- **Purpose:** init FlutterFire + opções geradas pela CLI.
- **Location:** `lib/core/firebase/` (`firebase_options.dart` gerado).
- **Reuses:** `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`.

### AuthRepository
- **Purpose:** login/logout Google com split por plataforma + stream do usuário.
- **Interfaces:**
  - `Stream<AppUser?> authStateChanges()`
  - `Future<void> signInWithGoogle()` — `kIsWeb ? signInWithPopup(GoogleAuthProvider()) : google_sign_in→signInWithCredential`
  - `Future<void> signOut()`
- **Deps:** `firebase_auth`, `google_sign_in` (só Android).
- **Mapeia:** `AUTH-01..04`.

### PlaylistRepository
- **Interfaces:**
  - `Stream<List<Playlist>> watchMyPlaylists(uid)` — `arrayContains`
  - `Stream<Playlist> watchPlaylist(id)`
  - `Future<Playlist> create(name, owner)` — gera code único (transação)
  - `Future<void> joinByCode(code, user)` — query code → `arrayUnion`
  - `Future<void> leave(id, uid)` / `removeMember(id, uid)` / `delete(id)`
- **Mapeia:** `PLST-01..05`.

### SongRepository
- **Interfaces:**
  - `Stream<List<Song>> watchSongs(playlistId)` — orderBy `order`
  - `Future<void> add(playlistId, song)` — detecta provider pelo domínio do link
  - `Future<void> remove(playlistId, songId)`
  - `Future<void> reorder(playlistId, songId, newOrder)`
- **Mapeia:** `SONG-01..05`.

### Provider detection (util)
- `providerFromUrl(url)`: domínio contém `spotify` → spotify; `youtu` → youtube; senão other. `lib/core/utils/`.

---

## Regras de Segurança Firestore (rascunho)

```
match /playlists/{pid} {
  allow read:   if isMember();
  allow create: if signedIn() && request.resource.data.ownerId == uid()
                 && uid() in request.resource.data.memberIds;
  // membros editam tudo (nome, members, songs); só dono deleta
  allow update: if isMember();        // refinar: membro só altera próprio uid em memberIds
  allow delete: if isOwner();

  match /songs/{sid} {
    allow read, create, update, delete: if isMemberOf(pid);
  }
}
function uid()       { return request.auth.uid; }
function signedIn()  { return request.auth != null; }
function isMember()  { return signedIn() && uid() in resource.data.memberIds; }
function isOwner()   { return signedIn() && uid() == resource.data.ownerId; }
```

> ⚠️ A regra de `update` precisa endurecer (M2): garantir que membro comum só adiciona o próprio uid / dono não é removível. No v1 MVP, `isMember()` basta pra demo. **Mapeia `PLST-06`.**

---

## Error Handling

| Cenário | Tratamento | UX |
| --- | --- | --- |
| Código de convite inválido | query vazia → `Result.error` | SnackBar "código inválido" |
| Colisão de `code` na criação | retry na transação | transparente |
| Offline (add/remove) | cache offline do Firestore enfileira | otimista; reverte se erro definitivo |
| Login cancelado/falho | catch → volta ao login | mensagem clara |
| Playlist deletada com tela aberta | stream emite doc inexistente | volta pra lista, sem crash |

---

## Tech Decisions

| Decisão | Escolha | Porquê |
| --- | --- | --- |
| State mgmt | Riverpod | streams como providers, testável, sem boilerplate de Provider |
| Plataformas `flutter create` | `android,web` | Firestore não roda Linux nativo; Web é o dev surface |
| Auth split | `kIsWeb` popup vs google_sign_in | google_sign_in não cobre Web do mesmo jeito; popup é o caminho Web oficial |
| Songs como subcoleção | sim | stream isolado por playlist, delete em cascata via batch |
| `order` float | sim | reordenar sem reescrever a lista toda |
| Geração de modelos | `withConverter` (Firestore) | tipagem forte sem codegen pesado no v1 |

---

## Dependências (pubspec, a fixar versões no scaffold)

`firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `flutter_riverpod`, `url_launcher`, `go_router` (navegação). Versões resolvidas via `flutter pub add` no scaffold (Knowledge Chain: confirmar APIs atuais ao instalar).
