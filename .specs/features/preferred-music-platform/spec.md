# Plataforma de Musica Preferida — Especificacao

## Problema

As musicas guardam o link da fonte usada na adicao, que pode nao ser a
plataforma usada por quem toca na faixa. O app precisa lembrar a preferencia
local do usuario e encaminhar qualquer musica para essa plataforma.

## Escopo

- Na primeira execucao do dispositivo/navegador, exigir a escolha entre
  Spotify, YouTube Music e Apple Music.
- Persistir a escolha localmente.
- Ao tocar em uma musica, abrir uma busca por titulo e artista na plataforma
  escolhida.

## Fora de Escopo

- Sincronizar a preferencia pelo Firebase ou entre dispositivos.
- Resolver o ID exato da faixa em cada plataforma.
- Tela para alterar a preferencia depois do onboarding.

## Requisitos

| ID | Criterio de aceitacao |
| --- | --- |
| PMP-01 | WHEN nao houver preferencia salva THEN o app SHALL exibir a escolha de plataforma antes das demais telas. |
| PMP-02 | WHEN o usuario escolher uma plataforma THEN o app SHALL persistir a escolha localmente e liberar a navegacao normal. |
| PMP-03 | WHEN houver preferencia salva THEN o app SHALL pular a escolha nas inicializacoes seguintes. |
| PMP-04 | WHEN o usuario tocar em uma musica THEN o app SHALL abrir uma busca por titulo e artista no Spotify, YouTube Music ou Apple Music escolhido. |
| PMP-05 | WHEN a musica nao possuir artista THEN a busca SHALL usar somente o titulo. |

## Sucesso

- [x] Os requisitos PMP-01 a PMP-05 possuem testes automatizados.
- [x] `flutter analyze` e `flutter test` passam.
