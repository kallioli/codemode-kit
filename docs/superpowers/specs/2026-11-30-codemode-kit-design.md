# codemode-kit : conception

Date : 2026-11-30
Statut : validé

## 1. Intention

codemode-kit est un dépôt partageable (https://github.com/kallioli/codemode-kit) qui outille
le « code mode » : plutôt que de brancher des serveurs MCP volumineux ou de faire transiter de
gros contenus par la conversation, l'agent pilote des **outils CLI** guidés par des **skills**
courtes. Objectif : être efficace et économe en tokens, sur plusieurs postes, et pouvoir être
partagé avec d'autres personnes.

Le kit démarre « soft » avec un seul domaine : **Ghostbit**, le service de paste chiffré de bout
en bout de stackopshq.

## 2. Principes (non négociables)

1. **Ne pas réinventer la roue.** Pour chaque besoin, on cherche d'abord un outil CLI complet et
   maintenu. On ne développe que si rien de satisfaisant n'existe, et la recherche est
   documentée (outil retenu, outils écartés et pourquoi).
2. **Tout nouveau développement se fait en Rust.**
3. **Linux et macOS d'abord.** Windows s'adapte (équivalent natif documenté quand il existe).
4. **Aucun secret dans le dépôt.** La gestion des identifiants est hors périmètre ; un projet
   séparé, `vault-ai`, fournira plus tard les secrets via sa propre skill.
5. **Économie de tokens.** Chaque skill privilégie les sorties minimales (`--quiet`, JSON filtré,
   limites) et ne charge son contenu détaillé qu'à l'usage.
6. **Aucune mention d'assistant IA comme auteur** dans le dépôt (commits, code, documentation) ;
   pas de `CLAUDE.md` ni de dossier `.claude/` commité. Le dossier `.claude-plugin/`, exigé par
   le format de plugin, est la seule exception.

## 3. Objectifs, non-objectifs, anti-objectifs

**Objectifs (v1)**
- Squelette de dépôt installable comme catalogue de plugins Claude Code depuis GitLab.
- Une skill `ghostbit` qui couvre les usages listés en section 5.
- Une skill méta `new-tool` qui encode le principe 1 (rechercher avant de développer) et le
  gabarit d'une nouvelle skill.
- README en français expliquant installation, mise à jour et contribution.

**Non-objectifs (v1)**
- Pas de code Rust tant qu'aucun besoin sans outil existant n'est identifié. Pas de workspace
  Cargo vide.
- Pas de commande `doctor` ni d'installateur automatique d'outils externes.
- Pas de gestion de secrets (attend `vault-ai`).
- Pas de CI de compilation (viendra avec le premier outil Rust).

**Anti-objectifs (échec même si « ça marche »)**
- Un secret qui apparaît en clair dans le contexte de l'agent, une ligne de commande, un
  historique shell ou un fichier commité.
- Une skill longue qui consomme plus de tokens que l'appel direct qu'elle remplace.
- Un outil maison qui duplique une CLI existante.
- L'agent qui envoie lui-même un lien à un tiers (client, collègue) sans que l'utilisateur le
  fasse.

## 4. Approche retenue

| Option | Résumé | Arbitrage |
|---|---|---|
| **A. Plugin Claude Code (retenue)** | Le dépôt est un catalogue de plugins ; chaque skill est un dossier `SKILL.md` (plus scripts éventuels). Installation par `/plugin marketplace add`, mise à jour par `/plugin update`. | Le plus simple à partager et à mettre à jour ; seule la description des skills occupe le contexte au repos. Lié à Claude Code pour l'installation, mais les `SKILL.md` restent lisibles par d'autres agents. |
| B. Dépôt + script d'installation | Liens symboliques vers `~/.claude/skills`, dossier `bin` dans le PATH. | Indépendant de l'agent, mais `git pull` manuel sur chaque poste et écarts Windows/Unix à gérer soi-même. |
| C. Binaire Rust unique | Une CLI à sous-commandes, une skill par domaine. | Contredit le principe 1 quand des CLI existent déjà ; lourd pour démarrer. |

Choix de l'utilisateur : partir sur A (l'utilisateur a délégué le « comment »), avec le Rust
réservé aux trous. Python et PowerShell ont été écartés pour tout nouveau code.

## 5. Skill `ghostbit`

### 5.1 Outil retenu

CLI officielle **`gbit`** (`pip install ghostbit-cli`, ou `pipx install ghostbit-cli`). Sous
Windows, alternative native : module PowerShell 7 `Ghostbit` fourni dans le dépôt
stackopshq/ghostbit (`cli/powershell`), mêmes commandes. Aucun développement maison.

Commandes utilisées par la skill :

| Besoin | Commande |
|---|---|
| Créer, URL seule | `… \| gbit -q [options]` ou `gbit <fichier> -q` |
| Créer, réponse complète | `gbit … --json` |
| Lire | `gbit view <url>` (sortie redirigée : texte brut) |
| Supprimer | `gbit delete <url>` (jeton dans le fragment après `~`) |
| Historique local | `gbit list` |
| Configuration | `gbit config show`, `gbit config set server <url>` |

Options : `--burn`, `--expires <s>`, `--max-views <n>`, `--lang`, `--no-history`, `--server`.

### 5.2 Usages couverts

1. **Partager du code ou des données sensibles avec un humain** (ex. identifiants pour un
   client).
2. **Passer un secret d'une session IA à une autre**, sur la même machine ou entre machines.
3. **Passer du contexte entre sessions ou agents** : transmettre l'URL d'un gros log, diff ou
   plan plutôt que son contenu.
4. **Transférer un fichier vers une machine distante** sans `scp`.
5. **Lire un paste reçu** (lien d'un client, d'un collègue, d'un ticket).

### 5.3 Règles de sécurité (cœur de la skill)

- **Un secret ne transite jamais par le contexte de l'agent.**
  - Émission : la valeur est produite par une commande et envoyée directement dans `gbit`
    (`<source> | gbit --burn --no-history -e 3600 -q`). L'agent ne voit que l'URL.
  - Réception d'un secret : `gbit view <url>` est redirigé vers un fichier à permissions
    restreintes (`umask 077`) ou capturé dans une variable d'environnement, jamais affiché.
- **Mécanique de réception (décision de conception).** Chaque appel shell de l'agent part d'un
  shell neuf : une variable d'environnement ne survit pas d'un appel à l'autre. Règles :
  - consommation dans le **même appel** : `VAR="$(gbit view <url>)" <commande>` ou
    `gbit view <url> | <commande qui lit stdin>` ; jamais de `$(cat fichier)` passé en argument
    (visible dans la liste des processus) ;
  - si le secret doit servir plus tard : fichier dans
    `${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/codemode-kit/`, créé avec `umask 077`, consommé par
    redirection (`< fichier`) ou option `--*-file` de l'outil cible, puis supprimé dès l'usage
    terminé ; l'agent annonce le chemin et le supprime en fin de tâche.
- **Émission d'un secret que seul l'utilisateur connaît** (aucune commande ne le produit) :
  l'agent ne le reçoit pas dans le chat. Il donne à l'utilisateur la commande à lancer lui-même
  dans son terminal (préfixe `!` dans Claude Code), par exemple
  `! gbit --burn --no-history -e 3600 -q` puis saisie sur stdin et Ctrl-D, et récupère l'URL
  affichée.
- **Contenu ambigu** (log, diff, fichier de config pouvant contenir des jetons) : traité comme
  sensible par défaut (régime burn, 1 h, `--no-history`), sauf indication contraire de
  l'utilisateur.
- **Lecture d'un lien reçu** : un lien fourni par l'utilisateur vaut accord de lecture. La
  sortie est écrite dans un fichier (règles ci-dessus) ; l'agent indique taille et nature
  (code, texte, apparence de secret) et n'affiche le contenu que si ce n'est manifestement pas
  un secret ou si l'utilisateur le demande.
- **L'URL est elle-même un secret** (elle porte la clé). Pour tout contenu sensible :
  `--burn` obligatoire, durée courte (défaut 1 h), `--no-history`.
- **Mots de passe Ghostbit interdits à l'agent** : `-p` sans valeur ouvre une saisie
  interactive (bloquante) et `--password <valeur>` expose la valeur dans la liste des
  processus.
- **Lecture d'un paste `--burn` = destruction.** Avant de lire un lien reçu dont on ignore la
  nature, l'agent prévient que la lecture peut le détruire, et capture la sortie dans un
  fichier pour ne pas avoir à relire.
- **L'agent ne transmet jamais un lien à un tiers.** Il le donne à l'utilisateur, qui l'envoie.
- Contenu non sensible (usages 3 et 4) : pas de `--burn` imposé, mais une expiration par défaut
  (24 h) et `-q`.

### 5.4 Déclenchement

La description de la skill la déclenche sur : partager, envoyer ou transmettre du code, un
fichier, un log ou un secret ; un lien Ghostbit ou d'instance de paste à lire ; passer du
contexte à une autre session. L'agent n'utilise jamais Ghostbit de sa propre initiative pour
du contenu sensible sans demande explicite.

### 5.5 Windows et langue

- `SKILL.md` est écrit pour un shell POSIX (Linux, macOS, Git Bash). Les équivalents Windows
  (module PowerShell `Ghostbit`, chemin `%APPDATA%`, permissions de fichier, `Get-Command`)
  vont dans un fichier annexe `windows.md` du même dossier, que la skill ne charge que sous
  Windows. Le contexte n'est ainsi pas alourdi sur Linux et macOS.
- Corps des skills en anglais (code et instructions techniques) ; la **description de
  déclenchement** contient les termes français et anglais (partager, envoyer, secret, paste,
  share, send…) pour se déclencher quelle que soit la langue de l'utilisateur.

### 5.6 Prérequis et configuration

- La skill vérifie la présence de `gbit` (`command -v gbit`) et, sinon, indique la commande
  d'installation adaptée (pipx, pip ; module PowerShell sous Windows) sans l'exécuter.
- L'URL de l'instance est propre à chaque poste (`~/.config/ghostbit.toml`, ou
  `%APPDATA%\ghostbit\config.toml` sous Windows). Elle n'est jamais écrite dans le dépôt. Si
  `gbit config show` ne montre pas de serveur, la skill demande l'URL à l'utilisateur.

## 6. Structure du dépôt

```
codemode-kit/
├── .claude-plugin/
│   └── marketplace.json          # catalogue : liste des plugins
├── plugins/
│   ├── codemode-core/
│   │   ├── .claude-plugin/plugin.json
│   │   └── skills/new-tool/SKILL.md
│   └── ghostbit/
│       ├── .claude-plugin/plugin.json
│       └── skills/ghostbit/SKILL.md
├── docs/
│   ├── tools.md                  # registre : besoin, outil retenu, outils écartés
│   └── superpowers/specs/        # conceptions
├── README.md
└── .gitignore
```

- **Un plugin par domaine** : chacun n'installe que ce dont il a besoin, et chaque skill
  installée ajoute sa description au contexte. `codemode-core` contient les skills transverses.
- Les futurs outils Rust vivront dans `crates/<nom>/` (workspace Cargo créé à ce moment-là),
  avec binaires publiés par la CI GitLab pour Linux, macOS (x86_64, aarch64) et Windows.

## 7. Skill méta `new-tool`

Déclenchée quand l'utilisateur veut outiller un nouveau besoin ou ajouter une skill au kit.
Elle impose :
1. Rechercher une CLI existante (officielle d'abord, puis communautaire maintenue) et noter le
   résultat dans `docs/tools.md`.
2. Si une CLI convient : créer un plugin `plugins/<domaine>/` avec une skill qui n'expose que
   les commandes utiles en sortie compacte.
3. Sinon seulement : développer l'outil en Rust dans `crates/<nom>/`.
4. Gabarit de `SKILL.md` : description de déclenchement précise, prérequis, commandes en
   tableau, règles de sécurité, exemples courts. Cible : moins de 150 lignes.

## 8. Installation (README)

```
/plugin marketplace add https://github.com/kallioli/codemode-kit.git
/plugin install ghostbit@codemode-kit
/plugin install codemode-core@codemode-kit
```

Mise à jour : `/plugin marketplace update codemode-kit`.

## 9. Points de vérification préalables

- **Instance de validation** : l'instance Ghostbit de l'utilisateur. La validation réelle des cinq
  usages se fait sur un poste Linux ou macOS de l'utilisateur. L'URL de l'instance reste hors du dépôt (config
  locale de chaque poste) ; elle peut figurer dans le README comme exemple.
- **Visibilité du dépôt** : d'abord privé, le dépôt est public sur GitHub depuis le 2026-12-15 ;
  aucune authentification git n'est nécessaire avant `/plugin marketplace add`.

- Avant d'écrire la skill, installer `gbit` et confirmer sur `gbit --help` les options
  utilisées (en particulier `-e` en secondes, les champs de `--json`, le comportement de
  `gbit view` quand la sortie est redirigée). La documentation lue le 2026-11-30 sert de base,
  mais la CLI fait foi.

## 10. Laissé au constructeur

- Rédaction exacte des `SKILL.md` dans le respect des sections 5 et 7.
- Contenu du `.gitignore` et du README.
- Versionnage des plugins (semver, à partir de `0.1.0`).
- Vérification : installer le catalogue localement, vérifier que les skills apparaissent et
  dérouler à la main chaque usage de la section 5.2 contre une instance Ghostbit.
