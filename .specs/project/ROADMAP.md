# Roadmap

**Current Milestone:** M1 — Fundação & Sync ao Vivo
**Status:** Planning

---

## M1 — Fundação & Sync ao Vivo

**Goal:** App roda em Android e Linux, usuário loga com Google, cria uma playlist e adiciona músicas que aparecem em tempo real em outro dispositivo.
**Target:** MVP demonstrável (vertical slice ponta a ponta).

### Features

**Project Scaffold & Firebase Setup** - PLANNED

- Projeto Flutter rodando em Android + Linux
- Firebase conectado (Firestore + Auth) via FlutterFire
- Estrutura de pastas, estado (Riverpod) e tema base

**Auth (Google Sign-In)** - PLANNED

- Login/logout com Google
- Sessão persistida; tela de login vs. tela autenticada
- Perfil do usuário (nome/foto) disponível pro app

**Playlists CRUD + Convite** - PLANNED

- Criar, listar e abrir playlists do usuário
- Convidar amigos por código/link; entrar numa playlist
- Membros e dono modelados no Firestore + regras de segurança

**Real-time Songs** - PLANNED

- Adicionar música (título, artista, gênero, link opcional)
- Lista atualiza ao vivo via stream do Firestore
- Remover/reordenar; ver quem adicionou cada música

---

## M2 — Letras & Polimento

**Goal:** Letras manuais por música e UX refinada pra uso real.

### Features

**Lyrics Manuais** - PLANNED

- Colar/editar letra por música; visualizar em tela dedicada
- Cache offline da letra após primeiro acesso

**UX & Robustez** - PLANNED

- Estados vazios, loading e erro tratados
- Abrir link em Spotify/YouTube via `url_launcher`
- Regras de segurança Firestore endurecidas + validação

---

## Future Considerations

- Busca integrada via API do Spotify (capa, artista automático)
- Letras automáticas via API (Genius)
- Player embutido / preview de 30s
- Reações ou votos nas músicas
- Web e iOS
