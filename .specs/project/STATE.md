# STATE — Memory

## Decisions

- **2026-06-05** Auth = Google Sign-In (Firebase Auth + `google_sign_in`). Mostra quem adicionou cada música.
- **2026-06-05** Letras = coladas manualmente (sem API externa no v1).
- **2026-06-05** Música = campos manuais (título/artista/gênero) + link opcional Spotify/YouTube. Sem player, sem busca via API.
- **2026-06-05** Estrutura = múltiplas playlists com convite por código/link (não sala global única).
- **2026-06-05** Estado = Riverpod (preferência inicial; revisar se virar dor).
- **2026-06-05** Plataforma alvo = Android; Linux desktop só pra dev/teste.
- **2026-06-05** Playlists: membros editam tudo, só dono deleta; convite por código curto perpétuo; membro sai / dono expulsa (dono não sai no v1).
- **2026-06-05** Songs: gênero = lista fixa + "Outro"; drag-drop pra reordenar; duplicata permitida; link só abre app externo (sem player).

## Blockers

- ~~Google Sign-In no Linux desktop~~ **RESOLVIDO 2026-06-05:** Firestore e google_sign_in NÃO suportam Linux nativo. Dev surface no Linux = **Web (Chrome)**. Plataformas = `android,web`. Auth split: Android `google_sign_in`+credential, Web `signInWithPopup`. Ver ARCHITECTURE.md.
- Regra de `update` do Firestore no v1 usa `isMember()` (permissivo) — endurecer em M2 pra membro comum não adulterar memberIds. Mapeado em PLST-06.

## Lessons

- **2026-06-05** FlutterFire nativo não cobre Linux desktop (cloud_firestore/google_sign_in). Web e Android são as superfícies viáveis. Sempre conferir suporte de plataforma antes de prometer "roda no Linux".

## Todos

- Planejamento M1 completo: specs(3) + ARCHITECTURE + TESTING + M1-TASKS(23) + docs/FIREBASE_SETUP.md.
- Host: Flutter 3.41.7 ✅, Dart 3.11.5 ✅, firebase CLI ❌, flutterfire CLI ❌.
- **AGUARDANDO USUÁRIO:** rodar guia `docs/FIREBASE_SETUP.md` (instalar CLIs, login, criar projeto Firebase, habilitar Auth+Firestore). Anotar Project ID.
- Retomar: usuário diz "retoma Execute do T1" → T1 (flutter create) → T2 (flutterfire configure com Project ID) → T3...

## Deferred Ideas

- Busca/integração API Spotify, letras via Genius, player embutido, reações/votos, Web+iOS. (ver ROADMAP Future Considerations)

## Preferences

- Usuário escreve em PT-BR. Docs em PT-BR.
