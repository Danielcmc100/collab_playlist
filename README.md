# Collab Setlists

App colaborativo de setlists/playlists em tempo real. Membros adicionam músicas e a lista atualiza ao vivo na tela de todos via streams do Firestore. Cada música mostra quem adicionou; reordenação por drag-drop; convite por código curto.

**Stack:** Flutter 3.41 · Cloud Firestore · Firebase Auth (Google Sign-In) · Riverpod · go_router

**Plataformas:** Android (alvo) e Web (dev surface). Linux desktop não é suportado — `cloud_firestore` e `google_sign_in` não rodam nativos no Linux; use Chrome para desenvolver/testar.

---

## Pré-requisitos

- Flutter SDK ^3.11.5 (`flutter --version`)
- Conta + projeto Firebase com **Authentication (Google)** e **Cloud Firestore** habilitados
- Para build Android: Android SDK + **NDK** instalado e licenças aceitas (`sdkmanager --licenses`)
- Opcional (deploy de regras): `firebase` CLI logado (`firebase login`)

O projeto já vem configurado para o Firebase `collab-setlists` (`lib/core/firebase/firebase_options.dart`, `android/app/google-services.json`). Para apontar para outro projeto, rode `flutterfire configure`.

---

## Setup

```bash
git clone <repo> collab_playlist
cd collab_playlist
flutter pub get
```

---

## Rodar

### Web (Chrome) — dev surface recomendado no Linux

```bash
flutter run -d chrome
```

Login na Web usa `signInWithPopup` (popup do Google).

### Android

```bash
flutter run        # com device/emulador conectado
# ou gerar APK debug:
flutter build apk --debug
```

> Se o build Android falhar com `LicenceNotAcceptedException` / NDK ausente, instale o NDK e aceite as licenças pelo Android Studio SDK Manager (ou `sdkmanager --licenses`). O build Web não precisa de NDK.

---

## Testes

```bash
flutter analyze          # análise estática (deve ficar limpo)
flutter test             # suíte completa (unit + widget)
flutter test test/features/auth/   # subconjunto
```

Estratégia: unit na lógica pura (models, converters, utils, repos via `fake_cloud_firestore`, providers) + widget tests nas telas-chave. Detalhes em `.specs/codebase/TESTING.md`.

---

## Regras de segurança do Firestore

`firestore.rules` + `firestore.indexes.json` definem acesso: membros leem/escrevem na playlist, só o dono deleta. Publicar:

```bash
firebase deploy --only firestore
```

---

## Estrutura

```
lib/
├── core/                  # firebase init, router, tema, utils compartilhados
│   ├── firebase/          # firebase_options.dart (gerado)
│   ├── router/            # go_router + auth gate
│   ├── theme/
│   └── utils/             # invite_code, link_provider
└── features/              # feature-first: domain / data / application / presentation
    ├── auth/              # Google Sign-In (split web/android), estado reativo de usuário
    ├── playlists/         # CRUD de playlists, convite por código, membros
    └── songs/             # músicas ao vivo: add, reorder, remover, abrir link
```

| Camada | Responsa |
|---|---|
| `presentation/` | Telas e widgets (consomem providers) |
| `application/` | Providers/notifiers Riverpod (streams → UI) |
| `domain/` | Modelos imutáveis + converters Firestore |
| `data/` | Repositories (Firestore/Auth) |

Planejamento e decisões em `.specs/` (PROJECT, ROADMAP, STATE, ARCHITECTURE, specs por feature, M1-TASKS).

---

## Fluxo do app

1. **Login** com Google → estado de usuário reativo global.
2. **Home** (`/`) lista suas setlists ao vivo; botão **+** cria, ícone de grupo entra por **código**.
3. **Detalhe** (`/playlist/:id`): código de convite copiável, membros (dono destacado), e a **lista de músicas ao vivo** (add via bottom sheet, reordenar arrastando, tocar abre o link no app externo).
```
