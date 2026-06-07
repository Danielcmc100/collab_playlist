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
- **2026-06-06 REVERSÃO PARCIAL** da decisão "sem busca/API" (2026-06-05): feature `song-enrichment` adiciona preenchimento automático de título/artista/capa **sem backend/sem segredos**. Fontes: **iTunes Search API** (busca por nome, público, CORS ok) + **oEmbed** Spotify/YouTube (link colado). Decisão usuário: link OU nome; sem Cloud Function. Player/OAuth seguem fora. Ver `.specs/features/song-enrichment/`.
- **2026-06-06 Song Enrichment UX simplificada:** tela de adição oferece apenas busca por nome; selecionar resultado salva imediatamente e fecha o bottom sheet. Manual/link/gênero/botão Adicionar removidos da UI.
- **2026-06-06 Navegação mobile:** corpos de todas as telas respeitam `SafeArea`; telas com `AppBar` usam `top: false`. Detalhe da playlist sempre exibe botão explícito "Voltar" para `/`, inclusive em acesso direto/loading/erro.
- **2026-06-06 Plataforma preferida:** na primeira execução local, usuário escolhe Spotify, YouTube Music ou Apple Music. Preferência fica em `shared_preferences`; tocar numa música abre busca por título + artista na plataforma escolhida.
- **2026-06-06 Convite por link:** membros copiam URL canônica `https://collab-setlists.web.app/join/{code}`; a rota preserva o convite durante autenticação, entra na playlist e abre o detalhe. Compartilhamento nativo direto segue fora do v1.

## Blockers

- ~~Google Sign-In no Linux desktop~~ **RESOLVIDO 2026-06-05:** Firestore e google_sign_in NÃO suportam Linux nativo. Dev surface no Linux = **Web (Chrome)**. Plataformas = `android,web`. Auth split: Android `google_sign_in`+credential, Web `signInWithPopup`. Ver ARCHITECTURE.md.
- Regra de `update` do Firestore no v1 usa `isMember()` (permissivo) — endurecer em M2 pra membro comum não adulterar memberIds. Mapeado em PLST-06.
- **2026-06-06 APK debug build bloqueado por AMBIENTE** (não código): NDK 28.2.13676358 não instalado e `sdkmanager` ausente → licença não aceita. Plugins Firebase puxam NDK. Ação do usuário: instalar NDK + aceitar licença via Android Studio SDK Manager (ou `sdkmanager --licenses`). `flutter build web` compila OK.
- **2026-06-06 Deploy das regras Firestore pendente**: `firestore.rules`/`firestore.indexes.json` escritos e referenciados em `firebase.json`, mas `firebase deploy --only firestore` ainda não rodado (precisa login firebase CLI). Passo manual.
- **2026-06-06 Deploy do Firebase Hosting pendente**: convite por link usa `https://collab-setlists.web.app/join/{code}` e o rewrite SPA já está em `firebase.json`; publicar com `firebase deploy --only hosting`.

## Lessons

- **2026-06-05** FlutterFire nativo não cobre Linux desktop (cloud_firestore/google_sign_in). Web e Android são as superfícies viáveis. Sempre conferir suporte de plataforma antes de prometer "roda no Linux".

## Todos

- **2026-06-06 Song Enrichment concluído (T1–T12):** busca por nome via iTunes,
  enriquecimento por link via oEmbed, persistência/exibição de capa e testes.
- **2026-06-06 Plataforma preferida concluída:** onboarding local obrigatório,
  persistência da escolha e abertura das músicas na plataforma selecionada.
- **2026-06-06 M1 EXECUTADO (T1–T22) via sub-agents em ondas paralelas.** 23 tasks: código completo, `flutter analyze` limpo, **71 testes verdes**, `flutter build web` OK. Commits atômicos por task. Versões resolvidas: google_sign_in 7.2.0, firebase_auth 6.5.2, cloud_firestore 6.5.0, flutter_riverpod 3.3.1, go_router 17.3.0.
- **Pendente (passos manuais do usuário):**
  1. Instalar Android NDK + aceitar licença (ver Blockers) → `flutter build apk --debug`.
  2. `firebase deploy --only firestore` pra publicar regras/índices.
  3. **T23 E2E ao vivo**: 2 janelas Chrome / 2 contas Google → criar playlist, entrar por código, add/reorder/remove música → confirmar sync <2s. Requer Firebase deployado + login Google real.
- Firebase já configurado: projeto `collab-setlists`, `firebase_options.dart` (android+web), `google-services.json` presentes.

## Deferred Ideas

- Spotify Web API/OAuth, letras via Genius, player embutido, reações/votos, Web+iOS. (ver ROADMAP Future Considerations)

## Preferences

- Usuário escreve em PT-BR. Docs em PT-BR.
