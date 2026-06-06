# Playlists — Context (decisões do usuário)

Gray areas resolvidos antes da spec (2026-06-05):

| Tema | Decisão | Implicação |
| --- | --- | --- |
| Permissões | Todos os membros editam tudo (add/remover músicas, convidar). Só o **dono** deleta a playlist. | Regras Firestore: write liberado a membros; delete só `ownerId`. |
| Convite | **Código curto perpétuo** (~6 chars), fixo por playlist. | Campo `code` único no doc; sem expiração/revogação no v1. |
| Membros | Membro pode **sair** sozinho; **dono pode expulsar** outros. Dono não sai (deleta ou transfere=futuro). | Regras: membro edita só o próprio uid em `memberIds`; dono edita qualquer; dono não removível. |

## Modelo de dados proposto (a confirmar no Design)

```
playlists/{playlistId}
  name: string
  ownerId: string (uid)
  code: string (6 chars, único)
  memberIds: [uid, ...]        # pra query "minhas playlists" (arrayContains)
  members: { uid: {name, photo} }  # pra exibir lista de membros sem N lookups
  createdAt: timestamp
```

Aberto pro Design: `members` como mapa no doc vs subcoleção; como garantir unicidade de `code` (transação/retry); índice pra `memberIds arrayContains`.
