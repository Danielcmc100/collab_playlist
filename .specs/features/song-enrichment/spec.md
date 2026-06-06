# Song Enrichment — Preenchimento automático (nome, artista, capa)

> **Reversão de decisão.** O spec original de Songs marcou "Busca via API Spotify" e
> "dados manuais" como _out of scope_ (ver [songs/spec.md](../songs/spec.md), Out of Scope,
> e STATE 2026-06-05). Esta feature reabre isso de forma **sem backend / sem segredos**,
> conforme decisão do usuário (ver [context.md](./context.md)).

## Problem Statement

O membro busca pelo nome da música, escolhe um resultado e volta imediatamente para a
playlist. O resultado escolhido fornece **título**, **artista**, **capa** e **link**,
reduzindo o fluxo de adição a duas ações.

## Goals

- [x] Buscar por nome → escolher resultado → título + artista + capa + link preenchidos.
- [x] Selecionar resultado → salvar imediatamente e voltar para a playlist.
- [x] Cada música na lista mostra a **capa** (fallback para ícone do provider quando não houver).
- [x] Zero segredos no app, zero Cloud Function (100% client-side).

## Out of Scope

| Feature | Reason |
| --- | --- |
| Player / preview de áudio | Mantém decisão original: link abre app externo |
| Spotify Web API / OAuth | Exige segredo + backend; decisão do usuário foi oEmbed/sem backend |
| Cache/persistência de resultados de busca | Busca é efêmera; só o escolhido é salvo |
| Upload/hospedagem própria de capa | Guardamos só a **URL** da capa (CDN da fonte) |
| Letras | Milestone posterior |
| Adição manual / gênero na adição | Fluxo atual oferece somente busca por nome |
| Enriquecimento por link na UI | Removido do fluxo atual por decisão do usuário |

## Fontes de Dados (verificadas 2026-06-06)

| Caminho | Fonte | Endpoint | Campos úteis |
| --- | --- | --- | --- |
| Busca por nome | **iTunes Search API** (público, sem auth) | `https://itunes.apple.com/search?term={q}&entity=song&limit=15` | `trackName`, `artistName`, `artworkUrl100`, `trackViewUrl` |
| Link Spotify | **oEmbed** | `https://open.spotify.com/oembed?url={url}` | `title`, `thumbnail_url` (⚠️ **sem artista**) |
| Link YouTube | **oEmbed** | `https://www.youtube.com/oembed?url={url}&format=json` | `title` (cru), `author_name`, `thumbnail_url` |
| Link outro | — | — | nenhum (mantém comportamento atual) |

> Capa iTunes: `artworkUrl100` vem em 100×100; subir resolução trocando `100x100bb` → `300x300bb`.

---

## User Stories

### P1: Buscar música por nome e preencher ⭐

**User Story**: Como membro, quero digitar o nome da música, ver resultados com capa e tocar
em um para preencher título, artista, capa e link automaticamente.

**Acceptance Criteria**:

1. WHEN o membro digita ≥2 caracteres no campo de busca e dispara a busca THEN system SHALL
   consultar a iTunes Search API e exibir até 15 resultados (capa + título + artista).
2. WHEN o membro toca em um resultado THEN system SHALL persistir `title`, `artist`, `coverUrl`
   e `link` (Apple Music `trackViewUrl`) e fechar o bottom sheet.
3. WHEN a busca não retorna nada THEN system SHALL exibir estado "nenhum resultado".
4. WHEN a busca falha (rede) THEN system SHALL avisar sem quebrar a tela.

**Independent Test**: Digitar "tempo perdido", tocar no resultado da Legião Urbana → form preenchido com capa.

---

### Superseded: Colar link e enriquecer

O serviço oEmbed continua disponível internamente, mas este fluxo não é mais exposto na UI.

---

### P1: Capa na lista de músicas ⭐

**User Story**: Como membro, quero ver a capa de cada música na setlist.

**Acceptance Criteria**:

1. WHEN uma música tem `coverUrl` THEN cada item da lista SHALL exibir a capa (miniatura) no leading.
2. WHEN não há `coverUrl` THEN system SHALL exibir o ícone do provider (comportamento atual).
3. WHEN a imagem falha ao carregar THEN system SHALL cair para o ícone do provider sem quebrar o layout.

**Independent Test**: Música com capa salva mostra miniatura; música antiga sem capa mostra ícone.

---

## Edge Cases

- WHEN web (Chrome dev) bloqueia oEmbed por **CORS** THEN o enriquecimento por link SHALL falhar
  graciosamente (story link, AC4) — no Android (alvo) não há CORS. iTunes Search tem CORS liberado.
- WHEN o título do YouTube vem como "Artista - Música" THEN system SHALL guardar o `title` cru
  (sem parsing frágil); usuário ajusta se quiser.
- WHEN o membro escolhe um resultado THEN título/artista ficam travados até acionar
  "Inserir manualmente".
- WHEN o membro escolhe resultado e depois cola outro link THEN o link é mantido sem novo
  enriquecimento até liberar o modo manual.
- WHEN offline THEN busca/enriquecimento SHALL falhar com aviso; adição manual continua funcionando.

---

## Requirement Traceability

| Requirement ID | Story | Status |
| --- | --- | --- |
| SENR-01 | Buscar por nome (iTunes) | Complete |
| SENR-02 | Selecionar resultado → salvar e fechar | Complete |
| SENR-03 | Enriquecer por link (oEmbed Spotify/YouTube) | Superseded na UI |
| SENR-04 | Capa na lista (com fallback) | Complete |
| SENR-05 | Campo `coverUrl` no modelo + persistência | Complete |

**ID format:** `SENR-NN` · **Coverage:** 5 total

---

## Success Criteria

- [x] Buscar nome → escolher → música salva e playlist reaberta.
- [x] Itens da lista mostram capa, com fallback para ícone.
- [x] Sem segredos, sem Cloud Function; `flutter analyze` limpo; testes verdes.
