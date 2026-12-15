# Registre des outils

Pour chaque besoin, on cherche d'abord une CLI complète et maintenue. On ne développe un outil
(en Rust) que si rien ne convient. Ce registre garde la trace de la recherche.

| Besoin | Outil retenu | Installation | Outils écartés | Date |
|---|---|---|---|---|
| Partage chiffré de code, fichiers et secrets | `gbit` (ghostbit-cli 1.5.0, officiel) ; Windows : module PowerShell `Ghostbit` | `pipx install ghostbit-cli` ; Windows : `cli/powershell` du dépôt stackopshq/ghostbit | API REST brute (le chiffrement côté client est obligatoire, à réimplémenter) ; développement maison (la CLI officielle couvre tout) | 2026-11-30 |
| Supervision Zabbix : diagnostic (problèmes, hôtes, items, historique), opérations (acquittement, maintenances), administration | `zabctl` (0.1.1, développement maison, dépôt github.com/kallioli/zabctl, MIT) | installeur des releases GitHub (Linux, macOS, Windows), voir README | `zabbix-cli` (zabbix-cli-uio 3.7.1, communautaire, Université d'Oslo : orienté administration, ni historique ni tendances, filtrage des problèmes limité, acquittement sans sévérité ni suppression, pas d'appel API générique, sortie JSON très verbeuse) ; `zbxctl` (Go, 0.3.0, créé en août 2026, trop jeune) ; `curl` + `jq` sur l'API JSON-RPC (recettes longues, jeton à manipuler à chaque appel) | 2026-11-30 |
| GitLab : merge requests, pipelines et jobs, issues, releases, API | `glab` (1.131.0, officiel GitLab) | `brew install glab` ; paquets Linux et Windows : docs.gitlab.com/cli | MCP GitLab (réponses JSON complètes, coûteuses) ; skill officielle `glab skills get glab` (expérimentale, environ 15 Ko, centrée sur l'écriture et non sur l'économie de tokens : la skill du kit y renvoie pour les écritures complexes) | 2026-11-30 |
| GitHub : pull requests, Actions (runs, journaux), releases, API | `gh` (2.106.0, officiel GitHub) | `brew install gh` ; paquets Linux et Windows : cli.github.com | MCP GitHub (réponses JSON complètes) ; skills communautaires de `gh skill search` (non vérifiées, aucune officielle) | 2026-11-30 |
| Jira (Cloud et auto-hébergé) : tickets, transitions, commentaires, sprints, epics, JQL | `jira` (jira-cli 1.7.0, ankitpokhrel, communautaire, Go, MIT) | binaire des releases GitHub (Linux, macOS, Windows) ; Homebrew, Nix, voir le wiki du projet | `acli` (CLI officielle Atlassian : Jira Cloud uniquement, l'instance de l'utilisateur est auto-hébergée) ; MCP Atlassian (Cloud, réponses JSON complètes) ; API REST avec `curl` (jeton à manipuler, JSON verbeux) ; skill officielle du dépôt `skills/jira-cli/SKILL.md` (bonne base de sécurité, pas d'économie de tokens, absente de la release 1.7.0) | 2026-12-01 |
| Installer les skills du kit dans tout agent (hors catalogues Claude Code et Codex) | `install.sh` et `install.ps1` du kit : `git clone`, catalogue Claude Code depuis le clone, liens (jonctions sous Windows) vers `~/.agents/skills/` pour les autres agents ; aucune dépendance à une forge ; facultatifs : `gh skill` (GitHub CLI 2.106.0, préversion), `skills` (Vercel Labs, MIT, Node.js 22.20 ou plus) | voir README, section « Autres agents » | imposer `gh skill` (préversion ; demande GitHub CLI alors que `git` suffit) ; développement Rust maison (git et les CLI existantes couvrent le besoin) ; ai-blueprint (n'installe que son propre modèle de méthode) ; `agent-skills-cli` et `@syndicats/agent-skills` (communautaires, npm, sans avantage sur `skills`) | 2026-12-01 |
| API Infomaniak : domaines, DNS, mail, kDrive, Public Cloud, Swiss Backup, VOD, streaming, newsletter, billetterie, kSuite, kChat | `ik` (ik-cli 0.1.0, développement maison, dépôt github.com/kallioli/ik-cli, MIT) | installeur des releases GitHub (Linux, macOS, Windows), voir README | pas de CLI officielle ; `infomaniak` 0.7.0 (peaktwilight, communautaire : centré sur le DNS, aucun commit depuis mars 2026, 19 pull requests sans réponse dont des correctifs de sécurité) ; `ik` 0.3.5 (VidGuiCode, communautaire : kSuite seulement, ni domaines ni DNS, absent de PyPI) ; `kdrive-cli` 0.1.0 (kilian-lm : kDrive seul, 3 commits) ; MCP Infomaniak (réponses JSON complètes, coûteuses) | 2026-12-15 |

## Notes par outil

### gbit

Vérifié sur la version 1.5.0 (aide et code source) :

- `-e` est en secondes ; sans `-e`, le paste **n'expire jamais**.
- Serveur par défaut `http://localhost:8000` ; `gbit config show` affiche `(default)` tant que
  rien n'est configuré.
- `gbit view` écrit le texte brut, octet pour octet, quand la sortie n'est pas un terminal.
- Le contenu lu sur stdin est envoyé tel quel, saut de ligne final compris : utiliser
  `printf %s` pour un secret.
- `--json` renvoie `id`, `url`, `delete_token`, `expires_at`, `burn`, `max_views`, `full_url` ;
  préférer `-q` (URL seule).
- L'historique local (`~/.local/share/ghostbit/history.jsonl`) enregistre l'URL complète,
  **clé comprise** : `--no-history` pour tout contenu sensible.
- Toute erreur (404, réseau, URL invalide) sort avec le code 1 et un message sur stderr.
- Options supplémentaires : `--compress` (gzip avant chiffrement), `--kdf argon2id`.
- La CLI Python stocke sa configuration dans `~/.config/ghostbit.toml` sur tous les systèmes,
  Windows compris ; le module PowerShell utilise `%APPDATA%\ghostbit\config.toml`.
- Vérifié en réel le 2026-12-15 (1.5.0) : `uv tool install ghostbit-cli` installe aussi la CLI
  (exécutables `gbit` et `ghostbit`) quand `pipx` manque. Instance injoignable (proxy qui
  refuse le tunnel) : `Could not connect to <serveur>`, code 1, rien sur la sortie standard.
  Les cinq usages contre une instance restent à valider depuis un poste qui la joint.

### zabctl

Client JSON-RPC Zabbix en Rust, écrit pour le kit et publié à part : github.com/kallioli/zabctl
(releases Linux, macOS et Windows produites par cargo-dist). Cible Zabbix 6.4 et plus (en-tête
`Authorization: Bearer`) ; développé contre une instance 7.4.16, vérifié en réel sur Zabbix
8.0.0 avec la 0.1.1 (lectures et `--dry-run` ; les écritures réelles sur des objets jetables
sont décrites dans la PR 1 du dépôt zabctl).

- API 8.0 : `host.massupdate` et `hostinterface.*` n'existent plus (zabctl passe par
  `host.update`) ; `mediatype.get` ne trie que par `mediatypeid`, `user.get` que par `userid`
  ou `username` (tri côté client depuis la 0.1.1).

- Configuration par variables d'environnement uniquement : `ZABBIX_URL` et `ZABBIX_API_TOKEN`
  (mêmes noms que zabbix-cli). Avec `--instance <nom>` : `ZABBIX_<NOM>_URL` et
  `ZABBIX_<NOM>_API_TOKEN`. Le jeton n'est jamais affiché.
- Sortie TSV compacte par défaut, `--json` pour des objets JSON un par ligne. Chaque liste a
  une limite par défaut ; un avertissement sur stderr signale une sortie tronquée.
- Les textes venus de Zabbix (noms d'hôtes, problèmes, valeurs) sont des données non fiables :
  tabulations et sauts de ligne remplacés, champs longs tronqués.
- Parité avec zabbix-cli 3.7.1 : chacune de ses 83 commandes a un équivalent, voir
  `PARITY.md` du dépôt zabctl. Écritures en masse avec `--dry-run` ; secrets (macros,
  mots de passe, SNMP) lus sur stdin (`-`) ou dans une variable (`env:VAR`), jamais affichés.
- Pièges de l'API 7.4 vérifiés : `template.massadd` n'a pas de paramètre `hosts` (lier un
  template passe par `host.massadd`) ; `selectMacros` n'accepte que `extend` ; avec
  `searchWildcardsEnabled`, la recherche porte sur la valeur entière.
- `zabctl call` donne accès à toute méthode de l'API ; une limite de 100 est ajoutée aux `*.get`
  qui n'en précisent pas (`--no-limit` pour l'enlever).
- Codes de sortie : 0 succès, 1 erreur de l'API, 2 usage ou valeur invalide (vérifiée avant tout
  appel), 3 configuration ou authentification,
  4 réseau ou HTTP, 5 objet introuvable.

### ik (ik-cli)

Client de l'API Infomaniak en Rust, écrit pour le kit et publié à part : github.com/kallioli/ik-cli
(releases Linux, macOS et Windows produites par cargo-dist). Aucune CLI officielle n'existe ; les
outils écartés n'ont été jugés que sur leur README et l'activité de leur dépôt, aucun n'a été
exécuté.

- État de la validation : la 0.1.0 n'a tourné qu'avec ses tests (faux serveur HTTP) et un jeton
  factice contre l'API réelle (rejet attendu, code 3). Aucune commande n'a encore été vérifiée
  avec un vrai jeton ; les chemins et les noms de champs viennent de la référence OpenAPI.
- Configuration par variable d'environnement uniquement : `INFOMANIAK_TOKEN`, ou
  `INFOMANIAK_<NOM>_TOKEN` avec `--profile <nom>`. Le jeton n'est jamais affiché.
- Sortie TSV compacte par défaut, `--json` pour des objets JSON un par ligne, `--fields` pour
  choisir les colonnes (chemins pointés pour les champs imbriqués). Chaque liste est bornée à
  50 lignes ; un avertissement sur stderr signale une sortie tronquée et nomme les autres champs.
- Catalogue embarqué (`ik ops search`, `ik ops show`) : les 1637 opérations de la référence
  OpenAPI publiée sur developer.infomaniak.com, avec paramètres, champs du corps et champs de
  la réponse, consultable sans jeton ni réseau. La référence ne décrit la réponse que pour 462
  des 822 lectures, et ne donne pas les scopes.
- Absents de la référence, donc du catalogue et des commandes : hébergement web, serveurs,
  certificats, facturation, commandes. `ik get` les atteint si l'on connaît le chemin.
- Chaque produit de la référence a des commandes de lecture. Les écritures dédiées se limitent
  au DNS (`dns add|set|rm`), aux alias et aux redirections mail ; le reste passe par
  `ik post|put|patch|delete`, avec `--dry-run` (champs secrets masqués).
- Organisation : les listes kDrive, Public Cloud, Swiss Backup, radio et VOD exigent
  `--account` (ou `IK_ACCOUNT`) ; `ik` refuse l'appel avant tout envoi (code 2).
- Limite des listes : `ik` envoie le paramètre que l'opération documente (`per_page` ou
  `limit`), aucun sinon. `/1/accounts` ignore `per_page`. Les listes de fichiers kDrive sont à
  curseur : la suite s'obtient avec `-q cursor=...`, affiché sur stderr.
- kChat est servi par un autre hôte, à donner dans `IK_KCHAT_URL` ; ses réponses n'ont pas
  l'enveloppe `{result, data}`. La forme de l'URL et les colonnes par défaut ne viennent pas de
  la référence : à vérifier.
- Dates : les champs `*_at` sont des horodatages Unix, affichés en UTC (`2027-05-09T16:01Z`).
- Proxy : `HTTPS_PROXY` est suivi, `NO_PROXY` ne l'est pas (limite de la bibliothèque HTTP).
- Codes de sortie : 0 succès, 1 erreur de l'API, 2 usage, 3 configuration ou jeton (401
  compris), 4 réseau, 5 introuvable (404, ou aucune opération dans le catalogue).

### glab

Vérifié sur la version 1.131.0 (aide et appels réels) :

- `-F json` (alias `--output json`) sur `mr`, `issue`, `ci` ; `--jq` filtre côté CLI. **`glab api`
  n'a pas `--jq`** : passer par `jq`, ou `--output ndjson`.
- Coût mesuré : `glab mr list -F json` pour 3 MR = 8,9 Ko ; avec `--jq` sur 4 champs, 250 octets.
- `glab ci trace <job>` imprime tout le journal (11 Ko pour un job de build), horodaté et
  coloré (séquences ANSI) ; sur un job en cours, il suit jusqu'à la fin.
- `glab ci get -p <pipeline> -F json` donne les jobs (`.jobs[]`, `status`, `id`, `name`).
- `glab ci view` est une interface interactive : inutilisable par un agent.
- Jeton : `glab auth status` ; variables `GITLAB_TOKEN`, `GITLAB_HOST`. `--show-token` affiche le
  jeton en clair.
- Skill officielle embarquée (`glab skills list`) : `glab` (350 lignes), `glab-stack`.
- `glab mr merge` : `--auto-merge` vaut `true` par défaut ; si le pipeline tourne, la fusion est
  seulement programmée.
- Filtre mesuré : les 11 Ko d'un job de build raté tombent à 3 lignes, dont la cause
  (recette de la skill `gitlab`).

### gh

Vérifié sur la version 2.106.0 (aide et appels réels) :

- `--json <champs>` obligatoire pour une sortie structurée, `--jq` intégré, y compris sur `gh api`.
- `gh run view <id> --log-failed` : 81 Ko pour trois jobs ratés (étape entière, environnement
  compris) ; disponible seulement quand **tout** le run est terminé, vide sinon.
- Les journaux d'Actions contiennent les couleurs ANSI sous forme de texte littéral (`^[[...m`)
  en plus des vraies séquences d'échappement.
- Juste après un push, `gh run list` peut ne pas encore lister le run : attendre et relister.
- `gh auth status` masque le jeton ; `gh auth token` et `--show-token` l'affichent.
- `gh skill` gère des skills tierces ; aucune skill officielle pour `gh` lui-même.
- Filtre mesuré : les 81 Ko des trois jobs ratés de zabctl tombent à 18 lignes avec le nom du
  job, le fichier et la ligne en cause (recette de la skill `github`).

### Installation multi-agents (gh skill, skills)

`gh skill` vérifié sur la version 2.106.0, en installant ce dépôt dans un dossier temporaire :

- `gh skill install --from-local <clone> --all` trouve les 6 skills du kit sans changement
  (`plugins/*/skills/*/SKILL.md`) et copie les annexes (`windows.md`, `manual-config.md`,
  `tests/`).
- Ajoute `metadata.local-path` (chemin absolu du clone) dans le frontmatter installé.
- `--agent` prend une seule valeur ; `--scope project|user` (défaut `project`) ; `--dir` force
  un dossier ; `--pin <tag|sha>` fige une version distante.
- Installation distante depuis GitHub seulement (`OWNER/REPO`). Après une installation
  locale, `gh skill update` répond « no GitHub metadata » et ne fait rien : mettre à jour par
  `git pull` puis réinstaller avec `--force`.

`skills` (Vercel Labs) d'après sa documentation, non exécuté : sources GitHub, GitLab, toute
URL git ou dossier local ; découvre aussi les skills déclarées dans
`.claude-plugin/marketplace.json` ; fichier `skills-lock.json` avec empreinte et commit ;
télémétrie active par défaut (`DISABLE_TELEMETRY=1`). Toujours figer la version : `npx
skills@latest` exécute du code distant non figé.

### jira (jira-cli)

Vérifié dans les sources de la version 1.7.0, puis en réel (lectures seulement) le 2026-12-01
sur Jira Server 8.20.30, depuis Windows (Git Bash), jeton d'accès personnel en `bearer`.

Vérifié en réel :

- **`jira init` échoue sur cette instance** : pour une installation `local` de version 8.5 ou
  plus, jira-cli appelle `/rest/api/2/issue/createmeta/<KEY>/issuetypes`
  (`internal/config/generator.go:620`), qui répond `404` sur Jira 8.20.30. Contournement :
  `.config.yml` écrit à la main (`plugins/jira/skills/jira/manual-config.md`), validé par `jira me`
  et les listes, epic comprise.
- Sans `--board`, `jira init` demande le tableau et échoue hors terminal (`Incorrect function`
  sous Windows).
- Listes `--plain --no-headers --columns key,status,summary` : environ 70 octets par ticket
  (30 tickets en 2 Ko), sans séquence ANSI. Sans `--columns`, `--plain` donne 4 colonnes
  (type, clé, résumé, état) alignées par tabulations.
- `issue view --plain` : emoji, lignes complétées par des espaces et codes couleur sur la ligne
  finale, même hors terminal. 1,6 Ko pour un ticket court, 9,8 Ko pour un ticket commenté ;
  `sed` (couleurs, espaces de fin) puis `grep -v '^$'` ramène à 0,5 et 1,9 Ko.
- `issue view --raw` : 9,8 Ko pour un ticket court ; `jq` sur 4 champs, une ligne.
- `sprint list` sur un tableau kanban : `No result found`, code de sortie 1.
- Clé inexistante : `ISSUE DOES NOT EXIST` puis `404`, code de sortie 1.
- `-p` sur un autre projet et `-s 'In Progress'` fonctionnent.
- PowerShell : `--columns key,status` sans guillemets devient un tableau ; jira-cli ne reçoit
  que `key` et affiche une liste fausse sans erreur. Avec `'key,status'`, sortie correcte.
- Écritures testées sur un ticket de test, toutes avec le code 0 et l'URL du
  ticket en sortie : `move` avec un nom de transition (`Reopen Issue`, `Resolve Issue`) ;
  `comment add --template` ; `assign x` puis `assign "$(jira me)"` ; `edit -s` (la description
  est conservée).
- `move` vers un nom inconnu : rien n'est modifié, code 1, `Available states for issue <KEY>:`
  suivi des **transitions** possibles. C'est la seule façon de les lister sans écrire.
- Sur ce workflow, `Reopen Issue` désassigne le ticket : une transition peut déclencher des
  actions du workflow.
- `comment add --template` : le Markdown est converti en syntaxe wiki Jira (blocs de code en
  `{code:language=bash}`, code en ligne en `{{...}}`, tirets et parenthèses échappés) ; `$HOME`,
  `!` et les accents arrivent intacts.
- `issue create -p PROJ -tTicket -s'...' --template <fichier> --no-input` : ticket créé (code 0,
  URL en sortie), description intacte. Le type n'a pas besoin de figurer dans `issue.types` de
  la configuration (qui ne listait que ceux du projet par défaut). Le ticket arrive dans l'état
  initial du workflow, non assigné, avec la priorité par défaut du projet.
- Vérifié le 2026-12-15 : une JQL (`-q`) contenant une condition `project` l'emporte sur le
  projet par défaut ; sans elle, même une recherche par clé d'un autre projet répond `No result
  found`.
- `ORDER BY` dans `-q` : `400`, `Expecting ',' but got 'ORDER'`, code 1, car jira-cli ajoute
  son propre tri. `--order-by <champ>` (défaut `created`) et `--reverse` fonctionnent.
- `--plain` sur plusieurs lignes : les colonnes sont séparées par un nombre variable de
  tabulations (alignement), donc un découpage par tabulation décale les champs vides.
- `comment add` sur un ticket fermé : `you do not have the permission to comment on this
  issue`, `400`, code 1, rien n'est écrit. `move` vers un état absent du workflow d'un ticket
  fermé : même comportement que plus haut, transitions listées, rien de modifié.

Lu dans les sources, pas encore vérifié en réel :

- Hors terminal (sortie non TTY, cas d'un agent), `issue list` et `issue view` passent seuls en
  mode texte, sans interface interactive ni pager ; sous Windows, aucun pager n'est utilisé.
- `issue list` : `--columns` accepte `type, key, summary, status,
  assignee, reporter, priority, resolution, created, updated, labels` ; `--paginate` vaut
  `0:100` par défaut, 100 au maximum par appel.
- `issue view` a `--plain`, `--raw` (réponse REST complète) et `--comments N` (1 par défaut).
- Jeton lu dans `JIRA_API_TOKEN`, sinon `.netrc`, sinon le trousseau du système (service
  `jira-cli`). `JIRA_AUTH_TYPE=bearer` pour un jeton d'accès personnel Data Center ; `jira init
  --auth-type` l'enregistre dans la configuration.
- Configuration : `$XDG_CONFIG_HOME/.jira/.config.yml`, sinon `~/.config/.jira/.config.yml`
  (Windows : `%USERPROFILE%\.config\.jira\.config.yml`) ; `-c` ou `JIRA_CONFIG_FILE` pour une autre.
  Elle contient les types de tickets et les champs personnalisés, pas le jeton.
- `--debug` affiche les en-têtes d'authentification.
- `issue create`, `comment add` : `--template <fichier>` ou `-` (stdin), `--no-input` ;
  `create` imprime l'URL du ticket.
- Baseline sans skill (2026-12-01) : listes non bornées, `view --plain` ignoré ; voir
  `plugins/jira/skills/jira/tests/scenarios.md`.

### zabbix-cli (écarté)

Vérifié sur la version 3.7.1 (aide, documentation et code source) : jeton par
`ZABBIX_API_TOKEN`, URL par `ZABBIX_URL`, sortie `--format json` enveloppée dans
`{message, errors, return_code, result}` avec des objets complets (environ 80 lignes par
hôte). Commandes de supervision limitées à `show_alarms`, `show_trigger_events`,
`show_last_values` et `acknowledge_event` (acquitter, fermer).
