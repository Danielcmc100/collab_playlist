# Firebase Setup — Collab Setlists

Pré-requisito pro Execute (tasks T2+). Faça com **sua conta Google**. Plano Spark (grátis) basta.

Plataformas do app: **Android** (alvo) + **Web** (dev surface no Linux). Sem Linux desktop nativo.

---

## 1. Instalar Firebase CLI

Opção A (script standalone, recomendado no Linux):
```bash
curl -sL https://firebase.tools | bash
```
Opção B (via npm, se já tem Node):
```bash
npm install -g firebase-tools
```
Verificar:
```bash
firebase --version
```

## 2. Login

```bash
firebase login
```
Abre o navegador → escolha sua conta Google → autorize.

## 3. Instalar FlutterFire CLI

```bash
dart pub global activate flutterfire_cli
```
Garanta o pub-cache no PATH (adicione ao `~/.bashrc` se faltar):
```bash
export PATH="$PATH":"$HOME/.pub-cache/bin"
```
Verificar:
```bash
flutterfire --version
```

## 4. Criar o projeto Firebase

Via CLI:
```bash
firebase projects:create collab-setlists --display-name "Collab Setlists"
```
(ou crie em https://console.firebase.google.com → "Adicionar projeto".)
Guarde o **Project ID** real (pode virar `collab-setlists-xxxx`).

## 5. Habilitar serviços no Console

No https://console.firebase.google.com → projeto:

- **Authentication** → Get started → aba *Sign-in method* → habilitar **Google** → salvar.
- **Firestore Database** → Create database → **modo de teste** (regras abertas por ~30 dias; substituídas pelo T22) → região (ex.: `southamerica-east1` ou `us-central1`).

## 6. (Feito no T2, dentro do projeto Flutter)

Depois do T1 (flutter create), de dentro da pasta do projeto:
```bash
flutter pub add firebase_core
flutterfire configure --project=<SEU_PROJECT_ID>
```
- Use o **Project ID** textual, não o **Project Number** numérico. Confira os dois com:
  ```bash
  firebase projects:list
  ```
  Exemplo: para `Project ID = collab-setlists` e `Project Number = 416239174563`, use:
  ```bash
  flutterfire configure --project=collab-setlists
  ```
- Selecione plataformas **android** e **web**.
- Gera `lib/firebase_options.dart` e registra os apps.

## 7. Google Sign-In nativo no Android (pra device/emulador)

Necessário só pra rodar no Android (Web não precisa — usa popup OAuth auto-criado):

1. Pegar o SHA-1 de debug:
   ```bash
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android
   ```
2. Console → Project Settings → seu app Android → **Add fingerprint** → cole o SHA-1.
3. Re-rode `flutterfire configure` (ou baixe o `google-services.json` atualizado) pra propagar o OAuth client.

> No **Web** o Google Sign-In usa `signInWithPopup` com o client OAuth web que o Firebase cria sozinho — sem passo extra.

---

## Checklist (marque antes de retomar o Execute)

- [ ] `firebase --version` ok
- [ ] `firebase login` feito
- [ ] `flutterfire --version` ok
- [ ] Projeto Firebase criado (anotar Project ID: __________)
- [ ] Authentication → Google habilitado
- [ ] Firestore criado (modo teste)
- [ ] (Android) SHA-1 adicionado — só quando for testar no emulador/device

Feito o checklist (itens 1–6), me chama: **"retoma Execute do T1"**.
