# codemode-kit

Des skills qui apprennent à un agent de code à piloter des **outils en ligne de commande
existants**, pour travailler vite et dépenser peu de tokens : pas de serveur MCP volumineux,
pas de gros contenus recopiés dans la conversation, seulement des commandes courtes à sortie
compacte.

Les skills suivent le standard ouvert [Agent Skills](https://agentskills.io) : elles marchent
avec **Claude Code**, **Codex** (OpenAI) et tout agent qui lit `~/.agents/skills/` (Gemini CLI,
Copilot CLI, Cursor...). Seule la description de chaque skill reste dans le contexte ; le
détail n'est lu qu'au moment où l'agent en a besoin. Licence MIT.

## Règles du kit

1. **On ne réinvente pas la roue** : pour chaque besoin, on cherche d'abord une CLI complète
   et maintenue. La recherche est consignée dans [`docs/tools.md`](docs/tools.md).
2. **Tout nouveau développement se fait en Rust**, et seulement si aucune CLI ne convient,
   dans son propre dépôt GitHub avec des releases Linux, macOS et Windows ; le kit ne garde
   que la skill. Seule exception : `install.sh` et `install.ps1`, qui ne font qu'appeler `git`
   et les agents.
3. **Linux et macOS d'abord** ; Windows s'adapte (fichier `windows.md` quand c'est utile).
4. **Aucun secret dans le dépôt**, ni URL d'instance dans la configuration. Les identifiants
   viennent de la connexion propre à chaque CLI ou d'une variable d'environnement.

## Plugins

| Plugin | Contenu |
|---|---|
| `ghostbit` | Partage chiffré de bout en bout (code, fichiers, secrets, contexte entre sessions) avec la CLI `gbit`. Un secret ne passe jamais par le contexte de l'agent. |
| `zabbix` | Supervision et administration Zabbix avec [`zabctl`](https://github.com/kallioli/zabctl), CLI Rust à sortie compacte publiée à part : problèmes, historique, acquittements, maintenances, hôtes, groupes, templates, macros, proxys, utilisateurs, import et export (parité avec zabbix-cli). |
| `infomaniak` | Domaines, DNS, mail, kDrive, Public Cloud, Swiss Backup, VOD, streaming, newsletter et le reste de l'API Infomaniak avec [`ik`](https://github.com/kallioli/ik-cli), CLI Rust à sortie compacte publiée à part, avec un catalogue hors ligne des opérations de l'API. |
| `gitlab` | Merge requests, pipelines et journaux de jobs, issues, releases avec `glab` : champs choisis, journaux réduits aux lignes d'erreur. |
| `github` | Pull requests, runs d'Actions et leurs journaux, releases, secrets avec `gh` : champs choisis, journaux réduits aux lignes d'erreur. |
| `jira` | Tickets, transitions, commentaires, sprints et epics Jira (Cloud ou auto-hébergé) avec `jira-cli` : colonnes choisies, listes bornées, JQL. |
| `codemode-core` | Skill `new-tool` : la méthode pour ajouter un outil au kit. |

## Installation

### Automatique (recommandée)

Le script détecte les agents présents et branche le kit sur chacun, par sa voie native :
Claude Code reçoit le catalogue de plugins (depuis le clone local) et tous les plugins ; Codex,
Gemini CLI, Copilot CLI, OpenCode et les autres reçoivent des liens dans `~/.agents/skills/`.
Il ne demande que `git`, ne touche qu'au clone (`~/.codemode-kit`), à ses propres liens et au
catalogue Claude Code, et laisse en place toute skill du même nom qui ne vient pas du kit.

```bash
curl -fsSL https://raw.githubusercontent.com/kallioli/codemode-kit/main/install.sh | sh
```

```powershell
irm https://raw.githubusercontent.com/kallioli/codemode-kit/main/install.ps1 | iex   # Windows : jonctions, sans droit administrateur
```

Pour lire le script avant de l'exécuter, clonez le dépôt puis lancez le script du clone :

```bash
git clone https://github.com/kallioli/codemode-kit.git ~/.codemode-kit && sh ~/.codemode-kit/install.sh
```

- Mise à jour : relancer la même commande.
- Simulation : `sh install.sh --dry-run` (PowerShell : `-DryRun`) affiche les commandes sans
  rien changer.
- Désinstallation : `sh install.sh --uninstall` (PowerShell : `-Uninstall`) retire les liens et
  le catalogue Claude Code ; le clone reste, à supprimer à la main.
- Variables : `CODEMODE_KIT_DIR` (clone), `CODEMODE_KIT_SKILLS_DIR` (dossier des liens),
  `CODEMODE_KIT_REPO` (dépôt source, par exemple un miroir).

### Manuelle

**Claude Code**

```
/plugin marketplace add https://github.com/kallioli/codemode-kit.git
/plugin install ghostbit@codemode-kit      # idem pour zabbix, infomaniak, gitlab, github, jira, codemode-core
```

Mise à jour : `/plugin marketplace update codemode-kit`.

**Codex (OpenAI)**

```bash
codex plugin marketplace add https://github.com/kallioli/codemode-kit.git
codex plugin add ghostbit@codemode-kit      # idem pour zabbix, infomaniak, gitlab, github, jira, codemode-core
```

Mise à jour : `codex plugin marketplace upgrade`. Ouvrez une nouvelle session pour charger les
skills. N'utilisez pas en même temps les plugins Codex et les liens de `~/.agents/skills/`,
que Codex lit aussi : chaque skill apparaîtrait deux fois. Le script d'installation le détecte :
si Codex a déjà les plugins du kit, il ne pose aucun lien quand Codex est le seul autre agent,
et il vous avertit du doublon sinon.

**Autres agents**

```bash
git clone https://github.com/kallioli/codemode-kit.git ~/.codemode-kit
mkdir -p ~/.agents/skills
for s in ~/.codemode-kit/plugins/*/skills/*/; do ln -sfn "${s%/}" ~/.agents/skills/; done
```

Facultatif, si vous utilisez déjà l'un de ces outils (aucun n'est requis) :
`gh skill install --from-local ~/.codemode-kit --all --agent <agent> --scope user` (GitHub CLI,
préversion) ou `DISABLE_TELEMETRY=1 npx skills@<version> add <dépôt> -g -a <agent>` (Vercel
Labs, Node.js 22.20 ou plus, version à figer).

## Configuration par outil

### Ghostbit

```bash
pipx install ghostbit-cli
gbit config set server https://paste.example.com   # exemple : votre instance
gbit config show
```

Sous Windows sans Python, le module PowerShell `Ghostbit` fait la même chose : voir
`plugins/ghostbit/skills/ghostbit/windows.md`.

### Zabbix

`zabctl` vit dans son propre dépôt, [github.com/kallioli/zabctl](https://github.com/kallioli/zabctl)
(Zabbix 6.4 ou plus). Linux et macOS :

```bash
curl --proto '=https' --tlsv1.2 -LsSf https://github.com/kallioli/zabctl/releases/latest/download/zabctl-installer.sh | sh
```

Windows (PowerShell) :

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://github.com/kallioli/zabctl/releases/latest/download/zabctl-installer.ps1 | iex"
```

Créez un jeton API dans Zabbix (Utilisateurs > Jetons API) et définissez, dans votre profil de
shell ou un fichier `chmod 600` qu'il charge :

```bash
export ZABBIX_URL=https://zabbix.example.com      # exemple : votre instance
export ZABBIX_API_TOKEN=...                        # jamais dans le dépôt
zabctl check
```

Plusieurs instances : `ZABBIX_<NOM>_URL` et `ZABBIX_<NOM>_API_TOKEN`, puis `zabctl -i <nom> ...`
ou `ZABCTL_INSTANCE=<nom>`.

### Infomaniak (`ik`)

`ik` vit dans son propre dépôt, [github.com/kallioli/ik-cli](https://github.com/kallioli/ik-cli)
(releases Linux, macOS et Windows) :

```bash
curl --proto '=https' --tlsv1.2 -LsSf https://github.com/kallioli/ik-cli/releases/latest/download/ik-cli-installer.sh | sh
```

```powershell
powershell -ExecutionPolicy Bypass -c "irm https://github.com/kallioli/ik-cli/releases/latest/download/ik-cli-installer.ps1 | iex"
```

Créez un jeton API dans le Manager Infomaniak, avec les scopes des produits voulus, et
définissez, dans votre profil de shell ou un fichier `chmod 600` qu'il charge :

```bash
export INFOMANIAK_TOKEN=...                        # jamais dans le dépôt
ik check
```

Plusieurs jetons : `INFOMANIAK_<NOM>_TOKEN`, puis `ik -p <nom> ...` ou `IK_PROFILE=<nom>`.
`IK_ACCOUNT=<id>` fixe l'organisation par défaut (identifiants : `ik accounts`).

### GitLab et GitHub

```bash
glab auth login        # https://docs.gitlab.com/cli (instance auto-hébergée : --hostname)
gh auth login          # https://cli.github.com
```

### Jira

Installez `jira` depuis les releases de github.com/ankitpokhrel/jira-cli (Linux, macOS,
Windows), puis, pour un Jira auto-hébergé avec un jeton d'accès personnel (Profil, Personal
Access Tokens) :

```bash
# ~/.config/jira/secrets.env (chmod 600), chargé par votre shell : JIRA_API_TOKEN=... et JIRA_AUTH_TYPE=bearer
jira init --installation local --server https://jira.example.com --login <utilisateur> --auth-type bearer --project <CLE>
```

Sous Windows, voir `plugins/jira/skills/jira/windows.md` (variables d'environnement utilisateur
saisies sans écho).

## Contribuer

Pour ajouter un outil, demandez-le à l'agent avec le plugin `codemode-core` installé : la
skill `new-tool` impose la recherche d'une CLI existante, l'entrée dans `docs/tools.md`, des
scénarios de test écrits avant la skill, et les contrôles avant commit.

Arborescence :

```
AGENTS.md                           consignes pour les agents (Claude Code : CLAUDE.md local avec @AGENTS.md)
.claude-plugin/marketplace.json     catalogue Claude Code (lu aussi par Codex)
.agents/plugins/marketplace.json    catalogue natif Codex
plugins/<domaine>/                  un plugin par domaine
  .claude-plugin/plugin.json        manifeste Claude Code
  plugin.json                       manifeste Agent Plugins (Codex et autres)
  skills/<skill>/SKILL.md           consignes pour l'agent (anglais, moins de 150 lignes)
  skills/<skill>/tests/scenarios.md scénarios de test
install.sh, install.ps1             installateurs (Linux et macOS, Windows)
tests/                              tests des installateurs
.github/workflows/checks.yml        contrôles automatiques à chaque push
docs/tools.md                       registre des outils retenus et écartés
docs/superpowers/                   conceptions et plans
```
