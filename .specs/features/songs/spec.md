# Real-time Songs — Specification

## Problem Statement

É o coração do app: dentro de uma playlist, membros adicionam músicas e a lista atualiza **instantaneamente na tela de todos** via streams do Firestore. Sem isso, é só uma lista estática — a mágica colaborativa ao vivo é o produto.

## Goals

- [ ] Música adicionada por um membro aparece nos outros dispositivos em < 2s.
- [ ] Cada música mostra quem a adicionou (nome/foto).
- [ ] Membros reordenam por drag-drop e a nova ordem reflete pra todos.

## Out of Scope

| Feature | Reason |
| --- | --- |
| Player / preview de áudio | Decisão: links abrem app externo |
| Spotify Web API / OAuth | Exige segredo + backend; enriquecimento client-side está em `song-enrichment` |
| Letras | Milestone M2 |
| Bloqueio de duplicatas | Decisão: duplicata é permitida |
| Votos/reações | Future Considerations |

---

## User Stories

### P1: Adicionar música (sync ao vivo) ⭐ MVP

**User Story**: Como membro, quero adicionar uma música (título, artista, gênero, link opcional) e que ela apareça pra todos na hora.

**Why P1**: É a proposta central do produto.

**Acceptance Criteria**:

1. WHEN membro submete título não vazio (+ artista, gênero, link opcionais) THEN system SHALL criar doc em `playlists/{id}/songs` com `title`, `artist`, `genre`, `link`, `provider`, `addedBy` (uid+nome+foto), `order`, `createdAt`.
2. WHEN o doc é criado THEN todos os membros com a playlist aberta SHALL ver a música surgir via stream em < 2s, sem refresh.
3. WHEN um link é colado THEN system SHALL detectar o provider pelo domínio (Spotify/YouTube/outro) e guardá-lo.
4. WHEN o título está vazio THEN system SHALL bloquear com validação.
5. WHEN o gênero é escolhido THEN system SHALL aceitar um da lista fixa (Indie, Rock, MPB, Pop, …) OU um valor livre via "Outro".

**Independent Test**: 2 dispositivos com a mesma playlist aberta; A adiciona "Tempo Perdido / Legião" e B vê aparecer ao vivo.

---

### P1: Ver lista de músicas ao vivo ⭐ MVP

**User Story**: Como membro, quero ver a lista de músicas da playlist atualizando em tempo real.

**Why P1**: O outro lado do sync; sem render ao vivo não há colaboração visível.

**Acceptance Criteria**:

1. WHEN membro abre a playlist THEN system SHALL exibir as músicas via stream, ordenadas por `order`.
2. WHEN qualquer membro adiciona/remove/reordena THEN a lista SHALL refletir pra todos sem ação manual.
3. WHEN a playlist não tem músicas THEN system SHALL exibir estado vazio com CTA "adicionar primeira música".
4. WHEN há link THEN cada item SHALL mostrar ícone do provider e abrir o app externo via `url_launcher` ao tocar.

**Independent Test**: Abrir playlist com músicas, ver lista; pedir a outro membro adicionar → aparece ao vivo.

---

### P1: Remover música ⭐ MVP

**User Story**: Como membro, quero remover uma música da playlist.

**Why P1**: Curadoria colaborativa precisa de remoção; todos os membros editam tudo (decisão).

**Acceptance Criteria**:

1. WHEN um membro remove uma música THEN system SHALL apagar o doc e a lista SHALL atualizar pra todos.
2. WHEN a remoção falha (offline) THEN system SHALL reverter a UI e avisar.

**Independent Test**: A remove uma música; some na tela de B ao vivo.

---

### P2: Reordenar (drag-drop)

**User Story**: Como membro, quero arrastar músicas pra mudar a ordem da setlist.

**Why P2**: Importante pra "setlist" (ordem importa), mas o sync básico funciona sem.

**Acceptance Criteria**:

1. WHEN membro arrasta um item pra nova posição THEN system SHALL persistir os novos valores de `order` e refletir pra todos via stream.
2. WHEN duas reordenações concorrem THEN system SHALL convergir sem itens sumindo (último write vence por campo `order`).

**Independent Test**: A arrasta música pro topo; B vê a nova ordem ao vivo.

---

## Edge Cases

- WHEN o link colado não é Spotify nem YouTube THEN system SHALL guardar como provider "outro" e ainda abrir no navegador.
- WHEN dois membros adicionam ao mesmo tempo THEN ambas as músicas SHALL coexistir (sem colisão; duplicata permitida).
- WHEN a playlist é deletada pelo dono enquanto alguém adiciona THEN a escrita SHALL falhar graciosamente (regra/checagem), sem crash.
- WHEN o título é muito longo THEN system SHALL validar/truncar (ex.: 120 chars).
- WHEN offline THEN adições SHALL enfileirar via cache offline do Firestore e sincronizar ao voltar.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| --- | --- | --- | --- |
| SONG-01 | P1: Adicionar música (sync) | - | Pending |
| SONG-02 | P1: Ver lista ao vivo | - | Pending |
| SONG-03 | P1: Remover música | - | Pending |
| SONG-04 | P2: Reordenar (drag-drop) | - | Pending |
| SONG-05 | Detecção de provider + abrir link | - | Pending |

**ID format:** `SONG-NN`
**Coverage:** 5 total, 0 mapeados a tasks ⚠️

---

## Success Criteria

- [ ] Música adicionada aparece em outro device em < 2s.
- [ ] Cada item mostra quem adicionou.
- [ ] Drag-drop persiste ordem pra todos.
- [ ] Link abre Spotify/YouTube no app externo.
- [ ] Funciona offline com sync posterior (cache Firestore).
