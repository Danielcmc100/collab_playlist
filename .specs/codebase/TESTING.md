# TESTING — Collab Setlists

**Estratégia:** Médio — unit na lógica pura + widget tests nas telas-chave. UI fina verificada manual no Chrome.

## Frameworks

- `flutter_test` (unit + widget) — vem com Flutter.
- `fake_cloud_firestore` — fake in-memory do Firestore pra testar repos sem rede.
- `mocktail` — fakes/mocks de AuthRepository e dependências.

## Test Coverage Matrix

| Code Layer | Pasta | Test Type | Parallel-Safe |
| --- | --- | --- | --- |
| Domain models / converters | `lib/features/*/domain/` | unit | Yes |
| Utils (provider detection, code gen) | `lib/core/utils/` | unit | Yes |
| Repositories | `lib/features/*/data/` | unit (fake_cloud_firestore) | Yes |
| Providers / notifiers | `lib/features/*/application/` | unit | Yes |
| Telas-chave (login, lista playlists, lista/add songs) | `lib/features/*/presentation/` | widget | Yes |
| UI trivial (dialogs simples, tiles) | idem | none (manual) | — |
| Firebase init / router / tema | `lib/core/` | none (manual) | — |

> Todos os tipos são parallel-safe: testes não compartilham estado mutável (cada um cria seu próprio `FakeFirebaseFirestore`/`ProviderContainer`).

## Gate Check Commands

| Gate | Comando | Quando |
| --- | --- | --- |
| quick | `flutter analyze && flutter test test/<arquivo>` | por task (só o teste da task) |
| full | `flutter analyze && flutter test` | fim de fase / antes de commit grande |
| build | `flutter build apk --debug` (Android) / `flutter build web` | fim de milestone |
| run | `flutter run -d chrome` | verificação manual ao vivo no Linux |

## Convenções

- Testes espelham `lib/` em `test/` (`test/features/auth/...`).
- Cada task que cria layer com teste exigido inclui o teste **na mesma task** (sem task de teste separada).
- "Test count: N pass" no Done When evita deleção silenciosa de teste.
