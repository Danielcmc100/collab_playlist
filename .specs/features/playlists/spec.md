# Playlists CRUD + Convite — Specification

## Problem Statement

Amigos precisam de um espaço compartilhado pra montar setlists juntos. Hoje não existe — músicas vão pra um chat e alguém consolida na mão. Esta feature cria a unidade colaborativa central: a **playlist**, com dono, membros e convite, sobre a qual o sync de músicas em tempo real (feature seguinte) vai operar.

## Goals

- [ ] Usuário cria uma playlist e entra na de um amigo via código em < 30s.
- [ ] Lista de playlists do usuário atualiza em tempo real (stream Firestore).
- [ ] Regras de segurança garantem que só membros leem/escrevem na playlist.

## Out of Scope

| Feature | Reason |
| --- | --- |
| Músicas dentro da playlist | Feature separada (Real-time Songs) |
| Letras | Milestone M2 |
| Papéis admin intermediários | Decisão: todos membros editam tudo; só dono deleta |
| Expirar/revogar código | Código é perpétuo no v1 (regenerável = futuro) |
| Compartilhamento nativo direto | No v1 o app copia o link; o membro escolhe onde enviar |

---

## User Stories

### P1: Criar playlist ⭐ MVP

**User Story**: Como usuário logado, quero criar uma playlist com nome, pra ter um espaço onde eu e amigos adicionamos músicas.

**Why P1**: É a unidade raiz; nada existe sem ela.

**Acceptance Criteria**:

1. WHEN usuário logado submete um nome não vazio THEN system SHALL criar doc em `playlists` com `name`, `ownerId`, `code` (6 chars único), `memberIds=[ownerId]`, `members` (mapa uid→{name,photo}), `createdAt`.
2. WHEN a playlist é criada THEN system SHALL navegar/abrir a playlist com o criador já como dono e membro.
3. WHEN o nome é vazio ou só espaços THEN system SHALL bloquear e mostrar erro de validação.
4. WHEN o código gerado colide com um existente THEN system SHALL regenerar até ser único.

**Independent Test**: Logar, criar "Show de Sábado", ver ela na lista com código visível.

---

### P1: Listar minhas playlists ⭐ MVP

**User Story**: Como usuário, quero ver todas as playlists de que participo, pra abrir e continuar de onde parei.

**Why P1**: Sem listagem o usuário não reencontra suas playlists.

**Acceptance Criteria**:

1. WHEN usuário abre a home THEN system SHALL exibir, via stream, todas as playlists onde `memberIds` contém seu uid.
2. WHEN outra pessoa cria/altera uma playlist da qual ele é membro THEN a lista SHALL atualizar sem refresh manual.
3. WHEN o usuário não participa de nenhuma playlist THEN system SHALL exibir estado vazio com CTA pra criar/entrar.

**Independent Test**: Com 2 contas, A cria playlist e adiciona B; B vê surgir na lista ao vivo.

---

### P1: Entrar via código ⭐ MVP

**User Story**: Como usuário, quero digitar o código de uma playlist pra virar membro dela.

**Why P1**: É o mecanismo de colaboração; sem entrar não há "compartilhado".

**Acceptance Criteria**:

1. WHEN usuário submete um código válido E ainda não é membro THEN system SHALL adicionar seu uid a `memberIds` e seus dados a `members`.
2. WHEN o código não corresponde a nenhuma playlist THEN system SHALL mostrar erro "código inválido".
3. WHEN o usuário já é membro daquela playlist THEN system SHALL apenas abri-la (sem duplicar).
4. WHEN a entrada conclui THEN a playlist SHALL aparecer na lista de ambos via stream.

**Independent Test**: B digita o código da playlist de A e passa a vê-la; A vê B na lista de membros.

---

### P1: Entrar via link ⭐ MVP

**User Story**: Como membro, quero copiar um link de convite para enviar a outras pessoas, para que elas entrem na playlist sem digitar o código.

**Why P1**: Reduz atrito no principal fluxo colaborativo e cumpre o convite por link previsto no escopo do projeto.

**Acceptance Criteria**:

1. WHEN um membro copia o link de convite THEN system SHALL copiar uma URL canônica contendo o código perpétuo da playlist.
2. WHEN uma pessoa autenticada abre um link válido THEN system SHALL adicioná-la como membro e abrir a playlist.
3. WHEN uma pessoa deslogada abre um link válido THEN system SHALL preservar o convite durante o login e concluir a entrada após autenticação.
4. WHEN uma pessoa abre um link inválido THEN system SHALL mostrar erro e permitir voltar à lista de playlists.

**Independent Test**: Copiar o link da playlist de A, abri-lo com a conta B e ver B entrar e abrir a playlist.

---

### P2: Ver detalhe e membros

**User Story**: Como membro, quero abrir a playlist e ver nome, código de convite e lista de membros.

**Why P2**: Necessário pra compartilhar código e dar contexto, mas a colaboração mínima funciona sem a tela rica.

**Acceptance Criteria**:

1. WHEN membro abre a playlist THEN system SHALL exibir nome, código (copiável) e membros com nome/foto, via stream.
2. WHEN o dono abre THEN system SHALL indicar visualmente quem é o dono.

**Independent Test**: Abrir playlist, copiar código, ver avatares dos membros.

---

### P2: Sair / expulsar

**User Story**: Como membro quero sair de uma playlist; como dono quero remover um membro.

**Why P2**: Higiene de acesso; não bloqueia o fluxo principal de colaboração.

**Acceptance Criteria**:

1. WHEN um membro (não-dono) escolhe sair THEN system SHALL remover seu uid de `memberIds`/`members` e tirar a playlist da lista dele.
2. WHEN o dono remove outro membro THEN system SHALL removê-lo de `memberIds`/`members`.
3. WHEN o dono escolhe deletar a playlist THEN system SHALL apagar o doc (e dados aninhados) pra todos.
4. WHEN um não-dono tenta deletar a playlist THEN system SHALL negar (regra de segurança).
5. WHEN o dono tenta "sair" THEN system SHALL orientar a deletar ou transferir (transferência = futuro; v1 bloqueia saída do dono).

**Independent Test**: B sai e some da lista; A (dono) expulsa C; A deleta a playlist e ela some pra todos.

---

## Edge Cases

- WHEN dois usuários entram com o mesmo código quase simultâneo THEN ambos SHALL ser adicionados (array union idempotente).
- WHEN o dono deleta a playlist enquanto um membro a tem aberta THEN o membro SHALL ser levado de volta à lista (stream encerra/doc some) sem crash.
- WHEN o nome tem comprimento excessivo THEN system SHALL truncar/validar (limite ex.: 80 chars).
- WHEN usuário desloga THEN streams de playlists SHALL ser cancelados.

---

## Requirement Traceability

| Requirement ID | Story | Phase | Status |
| --- | --- | --- | --- |
| PLST-01 | P1: Criar playlist | - | Pending |
| PLST-02 | P1: Listar minhas playlists | - | Pending |
| PLST-03 | P1: Entrar via código | - | Pending |
| PLST-04 | P2: Ver detalhe e membros | - | Pending |
| PLST-05 | P2: Sair / expulsar / deletar | - | Pending |
| PLST-06 | Regras de segurança Firestore (membros) | - | Pending |
| PLST-07 | P1: Entrar via link | Execute | Verified |

**ID format:** `PLST-NN`
**Status values:** Pending → In Design → In Tasks → Implementing → Verified
**Coverage:** 7 total, 0 mapeados a tasks ⚠️ (Design/Tasks pendentes)

---

## Success Criteria

- [ ] Criar + entrar via código em < 30s ponta a ponta.
- [ ] Lista de playlists atualiza ao vivo entre 2 dispositivos sem refresh.
- [ ] Não-membro não consegue ler nem escrever na playlist (validado nas regras).
- [ ] Zero crash nos edge cases de delete concorrente.
