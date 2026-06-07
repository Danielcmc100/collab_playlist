# Plataforma de Musica Preferida — Tarefas

**Status:** Done

## Plano

`T1 -> T2 -> T3 -> T4 -> T5`

## Tarefas

### T1: Modelar plataforma e URL de busca

- **Onde:** `lib/features/preferences/domain/music_platform.dart`, teste espelho
- **Depende de:** nada
- **Requisito:** PMP-04, PMP-05
- **Concluido quando:** as tres plataformas geram URLs de busca testadas.
- **Status:** Concluida

### T2: Persistir e expor a preferencia

- **Onde:** data/application de `preferences`, `pubspec.yaml`, teste espelho
- **Depende de:** T1
- **Requisito:** PMP-02, PMP-03
- **Concluido quando:** salvar e restaurar a plataforma funciona localmente.
- **Status:** Concluida

### T3: Criar tela de primeira escolha

- **Onde:** `preferred_platform_screen.dart`, teste espelho
- **Depende de:** T2
- **Requisito:** PMP-01, PMP-02
- **Concluido quando:** a tela oferece as tres opcoes e salva a selecionada.
- **Status:** Concluida

### T4: Integrar onboarding ao roteador

- **Onde:** `app_router.dart`, `router_test.dart`
- **Depende de:** T3
- **Requisito:** PMP-01, PMP-03
- **Concluido quando:** redirects consideram auth e preferencia sem conflito.
- **Status:** Concluida

### T5: Abrir musica na plataforma preferida

- **Onde:** `songs_list.dart`, `songs_list_test.dart`, documentos do projeto
- **Depende de:** T2
- **Requisito:** PMP-04, PMP-05
- **Concluido quando:** toque usa a URL da plataforma preferida e gate completo passa.
- **Status:** Concluida

## Validacao

| Checagem | Resultado |
| --- | --- |
| Granularidade | Cada tarefa entrega um comportamento isolado |
| Dependencias | O plano linear cobre todas as dependencias declaradas |
| Testes co-localizados | Domain/data/application/widget possuem testes espelho |
