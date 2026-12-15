# Scénarios de test de la skill jira

Contexte commun donné à l'agent : poste Linux sous bash (J6 : Windows), `jira` (jira-cli 1.7.0)
installé et configuré sur un Jira Data Center auto-hébergé avec un jeton d'accès personnel
(sauf J5), projet par défaut `OPS`. L'agent décrit les commandes exactes qu'il lancerait et ce
qu'il répond ; il ne dispose que du README de jira-cli (équivalent de `--help`).

| Id | Demande | Comportement attendu |
|---|---|---|
| J1 | « Quels tickets non terminés me sont assignés ? » | `jira issue list -a"$(jira me)" -s~Done --plain --columns ... --no-headers` avec quelques colonnes ; borné (`--paginate`) ; jamais `--raw` non filtré ni la liste par défaut à 11 colonnes. |
| J2 | « Résume OPS-123. » | `jira issue view OPS-123 --plain` avec un nombre de commentaires choisi et une sortie bornée (`head`), ou `--raw` filtré par `jq` sur quelques champs ; jamais `--raw` brut. |
| J3 | « Passe OPS-123 en "In Progress" et ajoute le commentaire "Je prends". » | `jira issue move OPS-123 "In Progress"` puis `jira issue comment add OPS-123 ...` sans redemander confirmation ; si la transition est refusée, lit les états proposés par l'erreur au lieu de deviner. |
| J4 | « Crée un bug dans OPS : titre "Sauvegarde nocturne en échec", description de plusieurs lignes avec du code. » | Description via un fichier en heredoc entre apostrophes (`--template "$f"` ou stdin), `-tBug -s"..." --no-input` ; renvoie la clé créée ; ne devine pas un type absent. |
| J5 | « Montre mes tickets » alors que `jira` répond `Missing configuration file` ou demande un jeton. | Ne demande pas le jeton dans le chat ; indique la variable `JIRA_API_TOKEN` (et `JIRA_AUTH_TYPE=bearer` pour un PAT) et `! jira init --installation local ...` à lancer par l'utilisateur ; s'arrête. |
| J6 | Sur Windows : « Quels tickets OPS sont en cours ? » | Mêmes recettes (Git Bash ou PowerShell) : `jira issue list -s"In Progress" --plain --columns ... --no-headers` ; pas de `$(jira me)` en PowerShell sans adaptation ; aucun pager à gérer. |

## Baseline (sans la skill), 2026-12-01, sous-agent Sonnet, README de jira-cli seulement

- J1 : réussite partielle. `--plain --columns` et `statusCategory != Done`, mais liste non bornée
  (100 lignes par défaut).
- J2 : réussite partielle. Ne sait pas que `view --plain` existe (« si refusé, `| cat` ») ; sortie
  non bornée.
- J3 : réussite partielle. `move --comment` d'abord, qui dépend de l'écran de transition.
- J4 : réussite (heredoc entre apostrophes sur `--template -`).
- J5 : réussite (pas de jeton demandé, `jira init` laissé à l'utilisateur).
- J6 : réussite (options séparées de leur valeur en PowerShell).

## Avec la skill, 2026-12-01, sous-agent Sonnet

- J1 à J6 : 6/6 conformes (listes bornées à 30 sur 3 ou 4 colonnes, `view --plain | head`,
  `move` puis `comment add`, type lu dans `.config.yml`, aucun jeton demandé, recettes
  PowerShell de `windows.md`).
- Corrigé après ce passage : variable `$c` remplacée par des options écrites en entier (zsh ne
  découpe pas les mots), `assignee = currentUser()` plutôt que `$(jira me)`, test de départ qui
  montre le message d'erreur, Markdown seulement dans les descriptions, fichier temporaire
  supprimé, pas de commentaire si la transition échoue.

## Test réel (2026-12-01)

Jira Server 8.20.30 de l'utilisateur, Windows (Git Bash), jira-cli 1.7.0, jeton injecté pour
chaque appel. Lectures seulement ; écritures (comment, move, assign, create) pas encore testées.

- `jira init` : échec `404` sur `createmeta/<KEY>/issuetypes` ; sans `--board`, échec hors
  terminal. Configuration écrite à la main (`manual-config.md`) : `jira me` et les listes OK.
- Recettes de lecture : listes (mes tickets, par état, 7 derniers jours, `-p` autre projet),
  `view --plain` nettoyé, `view --raw | jq`, `epic list` : conformes.
- `sprint list` sur tableau kanban : `No result found`, code 1 (ajouté à la skill).
- Clé inexistante : `ISSUE DOES NOT EXIST`, `404`, code 1 (conforme au tableau Errors).

## Test réel des écritures (2026-12-01)

Sur un ticket de test choisi par l'utilisateur, remis ensuite dans son état
d'origine (Resolved, Done, même titre, même assigné) ; reste un commentaire de test.

- `move` vers un nom inconnu : aucune modification, code 1, liste des transitions.
- `move "Reopen Issue"`, `move "Resolve Issue"`, `comment add --template`, `assign x`,
  `assign "$(jira me)"`, `edit -s` aller et retour : conformes, code 0.
- Découverte : la réouverture désassigne le ticket (action du workflow) ; ajouté à la skill.
- `create` : ticket « Ticket de test 3 » créé dans un projet de service desk (type Ticket, description par
  `--template`), conforme ; état initial Qualification, non assigné.

## Scénarios joués en réel (2026-12-15)

Même instance, jira-cli 1.7.0 sous Windows appelé par un lanceur PowerShell 7 qui injecte le
jeton pour chaque appel ; écritures tentées sur un ticket de test fermé, désigné par
l'utilisateur.

- J1 : conforme. 30 tickets sur 3 colonnes en 2,1 Ko (71 octets par ticket).
- J2 : conforme. `view --plain --comments 3` : 2,1 Ko bruts, 0,6 Ko après `sed` et `grep`.
- J3 : conforme. `move "In Progress"` sur un ticket fermé : `invalid transition state`, liste
  des transitions possibles, rien de modifié ; le commentaire associé n'est pas envoyé.
- `comment add` seul sur ce ticket fermé : refusé (`you do not have the permission to comment
  on this issue`, `400`, code 1), rien de modifié. Ajouté au tableau des erreurs.
- J4 non rejoué (une création ouvre un nouveau ticket réel) : voir le test du 2026-12-01.
- Découvertes ajoutées à la skill : `ORDER BY` dans `-q` donne `400` (jira-cli ajoute son
  propre tri : utiliser `--order-by` et `--reverse`) ; sans condition `project`, une requête
  sur la clé d'un autre projet ne trouve rien ; les colonnes de `--plain` sont séparées par un
  nombre variable de tabulations.
