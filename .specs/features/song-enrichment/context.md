# Context — Decisões do usuário (discuss)

Capturado em 2026-06-06 via discuss durante a fase Specify.

## Gray area 1 — Trigger UX

**Pergunta**: Como o usuário dispara o preenchimento (nome/artista/capa)?
**Decisão do usuário**: "Quero que seja possível pelo **link ou nome** da música."
→ Suportar **ambos** os fluxos.

## Gray area 2 — Fonte de dados / arquitetura

**Pergunta**: oEmbed (sem backend) vs Spotify Web API + Cloud Function (com segredo).
**Decisão do usuário**: **oEmbed / sem backend**.

## Conflito resolvido pelo agente

oEmbed **só funciona com URL** — não busca por nome. Spotify/YouTube search-by-name exigem
API key (= backend), o que contraria a decisão "sem backend".

**Resolução**: usar **iTunes Search API** (pública, sem segredo, com CORS) para a busca por
nome — retorna nome+artista+capa+link limpos. oEmbed cobre o fluxo de link colado.
Ambos 100% client-side. Introduz a Apple/iTunes como fonte de metadados (escolha visível ao
usuário, justificada por ser a única via sem backend que satisfaz "buscar por nome").

Endpoints validados por `curl` em 2026-06-06 (ver tabela no spec).

## Refinamento 2026-06-06 (sessão de execução) — OVERRIDE

Antes de implementar, o usuário refinou 3 pontos. Estas decisões **sobrescrevem** o
spec/design onde houver conflito:

- **Gray area 3 — Lock de campos**: "campos de nome e artista só ficam disponíveis se
  NÃO encontrar a música pelo nome". → Busca é o fluxo primário. Achou e escolheu →
  título/artista/capa **travados** (read-only). Não achou OU "inserir manualmente" →
  libera os campos. (Substitui o edge case do spec "autofill não trava edição".)
- **Gray area 4 — Trigger do link**: enriquecer **auto ao colar / sair do campo** de
  link (blur), sem botão "Buscar dados". (Substitui o botão no design §6/T9.)
- **Gray area 5 — Fonte da busca por nome**: confirmada **iTunes Search** (keyless).
  YouTube Music exigiria API key → quebra "sem segredos" → fica como ideia deferida.

## Refinamento 2026-06-06 — Busca única e adição imediata

Decisão do usuário: deixar **apenas "Buscar música"**. Ao selecionar um resultado, a
música é persistida imediatamente e o bottom sheet fecha, retornando à playlist.

Este refinamento substitui os fluxos de preenchimento manual, escolha de gênero,
enriquecimento por link na UI e botão "Adicionar". A integração oEmbed permanece no
serviço, mas não é exposta no fluxo atual.
