# Auth (Google Sign-In) — Specification

## Problem Statement

O app é colaborativo: precisa saber quem é cada usuário pra mostrar quem adicionou cada música e controlar acesso às playlists. Precisamos de login simples e confiável, sem gerenciar senhas. Google Sign-In resolve identidade + perfil (nome/foto) numa tacada.

## Goals

- [ ] Usuário entra com Google em ≤ 2 toques e a sessão persiste entre aberturas do app.
- [ ] Identidade (uid, nome, foto) disponível pro resto do app via estado reativo.
- [ ] Funciona no Android (alvo) e tem caminho validado pro Linux desktop (dev).

## Out of Scope

| Feature | Reason |
| --- | --- |
| Email/senha, Apple, telefone | Decisão: só Google no v1 |
| Edição de perfil / avatar custom | Usa nome/foto da conta Google |
| Recuperação de conta | Delegada ao Google |

---

## User Stories

### P1: Login com Google ⭐ MVP

**User Story**: Como visitante, quero entrar com minha conta Google pra usar o app já identificado.

**Why P1**: Sem auth não há identidade nem acesso às playlists.

**Acceptance Criteria**:

1. WHEN visitante toca "Entrar com Google" E completa o fluxo OAuth THEN system SHALL autenticar via Firebase Auth e disponibilizar uid/nome/foto.
2. WHEN a autenticação falha ou é cancelada THEN system SHALL voltar à tela de login com mensagem clara, sem crash.
3. WHEN o login conclui THEN system SHALL navegar pra tela autenticada (lista de playlists).

**Independent Test**: Tocar "Entrar com Google", escolher conta, cair na home com nome/foto exibidos.

---

### P1: Sessão persistida + logout ⭐ MVP

**User Story**: Como usuário, quero continuar logado ao reabrir o app e poder sair quando quiser.

**Why P1**: Relogar toda vez mata a experiência; logout é requisito básico.

**Acceptance Criteria**:

1. WHEN o app abre E existe sessão Firebase válida THEN system SHALL ir direto à tela autenticada (sem pedir login).
2. WHEN não há sessão THEN system SHALL exibir a tela de login.
3. WHEN usuário toca "Sair" THEN system SHALL encerrar a sessão (Firebase + Google) e voltar à tela de login.
4. WHILE o estado de auth está carregando THEN system SHALL exibir um splash/loading, evitando piscar telas.

**Independent Test**: Logar, fechar e reabrir app → continua logado. Tocar Sair → volta ao login.

---

### P2: Identidade pro resto do app

**User Story**: Como sistema, quero expor o usuário atual de forma reativa pras outras features (playlists, músicas) usarem.

**Why P2**: Habilita as demais features, mas não é demo-able sozinho.

**Acceptance Criteria**:

1. WHEN o estado de auth muda THEN system SHALL atualizar um provider/stream global de usuário atual.
2. WHEN uma feature precisa do uid/nome/foto THEN SHALL obtê-los desse estado sem reautenticar.

**Independent Test**: Provider de `currentUser` retorna dados corretos após login e null após logout (via teste/inspeção).

---

## Edge Cases

- WHEN o dispositivo está offline no login THEN system SHALL informar falta de conexão.
- WHEN o token expira em uso THEN system SHALL renovar silenciosamente (Firebase) ou deslogar com aviso se impossível.
- WHEN roda no Linux desktop THEN system SHALL usar o fluxo OAuth apropriado pra desktop (ver Blocker no STATE).

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| --- | --- | --- | --- |
| AUTH-01 | P1: Login com Google | - | Pending |
| AUTH-02 | P1: Sessão persistida + logout | - | Pending |
| AUTH-03 | P2: Estado global de usuário | - | Pending |
| AUTH-04 | Fluxo Linux desktop validado | - | Pending |

**ID format:** `AUTH-NN`
**Coverage:** 4 total, 0 mapeados a tasks ⚠️

---

## Success Criteria

- [ ] Login em ≤ 2 toques; sessão persiste ao reabrir.
- [ ] Logout limpa sessão Firebase + Google.
- [ ] `currentUser` reativo disponível pras demais features.
- [ ] Fluxo de login confirmado funcionando no Android e no Linux desktop.
