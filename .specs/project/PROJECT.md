# Collab Setlists

**Vision:** App colaborativo onde amigos montam setlists/playlists juntos — quando alguém adiciona uma música, a lista atualiza na tela de todos em tempo real.
**For:** Grupos de amigos, bandas e organizadores de eventos que curam músicas em conjunto.
**Solves:** Montar uma setlist a várias mãos hoje exige passar links no chat e consolidar manual; aqui é colaborativo, ao vivo e com letras à mão.

## Goals

- Adição de música reflete em todos os dispositivos em < 2s (via streams do Firestore).
- Usuário cria uma playlist e convida amigos por link/código em < 30s.
- Cada música pode carregar letra colada manualmente, acessível offline após primeiro load.

## Tech Stack

**Core:**

- Framework: Flutter (stable channel, Dart 3.x)
- Language: Dart 3.x
- Database: Cloud Firestore (real-time streams)

**Key dependencies:**

- `firebase_core`, `cloud_firestore` — backend e sync em tempo real
- `firebase_auth` + `google_sign_in` — login Google
- `riverpod` (ou `provider`) — gerência de estado
- `url_launcher` — abrir links Spotify/YouTube em app externo

**Plataformas:** Android (alvo primário) + Linux desktop (ambiente de teste/dev).

## Scope

**v1 includes:**

- Login com Google Sign-In
- Criar/listar múltiplas playlists; convidar amigos por código/link
- Adicionar música (título, artista, gênero, link Spotify/YouTube opcional) com sync em tempo real
- Reordenar/remover músicas; ver quem adicionou cada uma
- Anexar/ler letra colada manualmente por música

**Explicitly out of scope:**

- Player de áudio embutido (links abrem app externo)
- Busca/integração via API do Spotify ou Genius (letras são manuais)
- Web e iOS (foco Android; Linux só pra dev)
- Chat/comentários dentro da playlist

## Constraints

- Technical: Firestore real-time é o coração; modelar dados pra streams baratos e regras de segurança por membro da playlist.
- Resources: Dev solo, testando em Linux desktop e device/emulador Android.
- Plataforma: Google Sign-In precisa de config nativa (SHA-1 Android; client OAuth desktop pro Linux).
