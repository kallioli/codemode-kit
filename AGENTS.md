# AGENTS.md

Consignes pour tout agent de code (Claude Code, Codex, Gemini CLI, Copilot, Cursor...) qui
travaille dans ce dépôt. Claude Code ne lit pas `AGENTS.md` de lui-même : créez un `CLAUDE.md`
local, non versionné, qui contient la seule ligne `@AGENTS.md`.

## Nature du dépôt

Catalogue de plugins et de skills au standard Agent Skills, compatible Claude Code et Codex,
et utilisable par tout agent qui lit `~/.agents/skills/`. Chaque plugin enseigne à un agent à piloter
une **CLI** avec des commandes courtes à sortie compacte, pour économiser les tokens (pas de
serveur MCP, pas de gros contenus dans le contexte). La CLI est existante si possible, sinon un
outil Rust publié dans son propre dépôt (par exemple `zabctl`, github.com/kallioli/zabctl).
Ce dépôt ne contient aucun code compilé.

- `install.sh` (Linux, macOS) et `install.ps1` (Windows) : installateur qui détecte les agents
  et branche le kit (catalogue Claude Code, liens dans `~/.agents/skills/`). Seule exception à la
  règle Rust : du code d'appel à `git` et aux agents, sans logique métier. Tests :
  `tests/install.test.sh` et `tests/install.test.ps1`.

- Deux catalogues, à garder identiques (mêmes plugins, mêmes chemins) :
  `.claude-plugin/marketplace.json` (Claude Code, lu aussi par Codex) et
  `.agents/plugins/marketplace.json` (format natif Codex, `source: {"source": "local", "path": ...}`).
- Deux manifestes par plugin, mêmes `name`, `version` et `description` :
  `plugins/<domaine>/.claude-plugin/plugin.json` (Claude Code) et `plugins/<domaine>/plugin.json`
  (format Agent Plugins : `$schema`, `license: MIT`, `repository`). Description en français.
- `plugins/<domaine>/skills/<skill>/SKILL.md` : consignes pour l'agent ;
  `tests/scenarios.md` : scénarios de test et résultats ; `windows.md` : annexe Windows si besoin.
- `docs/tools.md` : registre des CLI retenues et écartées, avec les faits vérifiés par outil.
  Il fait foi pour le comportement des CLI (pièges, valeurs par défaut, codes de sortie).
- `docs/superpowers/` : conception et plan de la v1 (principes, choix d'architecture).

## Règles du kit (non négociables)

1. Chercher d'abord une CLI complète et maintenue ; consigner la recherche dans
   `docs/tools.md` **avant** de créer le plugin.
2. Tout nouveau développement se fait en **Rust**, uniquement si aucune CLI ne convient,
   dans son propre dépôt GitHub (MIT, releases cargo-dist Linux, macOS et Windows) ; le kit
   ne garde que la skill, qui l'installe depuis les releases.
3. Linux et macOS d'abord ; Windows via un `windows.md` quand le comportement diffère.
4. Aucun secret ni URL d'instance dans le dépôt : les identifiants viennent de la connexion
   propre à chaque CLI ou d'une variable d'environnement nommée dans la skill.

La procédure complète pour ajouter un outil est la skill
`plugins/codemode-core/skills/new-tool/SKILL.md` : la suivre plutôt que de la réinventer.

## Contrat d'un SKILL.md

- Corps en **anglais**, moins de 150 lignes. Ordre : frontmatter, paragraphe d'intention et
  règle centrale, « Before the first call » (vérification de présence et de configuration,
  ne jamais installer soi-même), recettes, tableau « Never », erreurs.
- `description` commence par « Use when » et liste les déclencheurs en français **et** en
  anglais ; elle ne résume pas les étapes.
- Écrite en mode test d'abord : 4 à 6 scénarios dans `tests/scenarios.md`, joués sur un
  sous-agent neuf sans la skill (baseline consignée), puis avec, jusqu'à tous conformes.
- Docs, README et manifestes en français.

## Vérifications avant commit

Commandes portables (Linux, macOS, Git Bash), avec `jq` :

```bash
command -v claude >/dev/null && claude plugin validate .   # si Claude Code est installé
for d in plugins/*/; do diff <(jq -S '{name,version,description}' "$d.claude-plugin/plugin.json") <(jq -S '{name,version,description}' "${d}plugin.json") >/dev/null || echo "manifestes différents : $d"; done
diff <(jq -r '.plugins[]|"\(.name) \(.source)"' .claude-plugin/marketplace.json) <(jq -r '.plugins[]|"\(.name) \(.source.path)"' .agents/plugins/marketplace.json)
sh tests/install.test.sh                          # Linux, macOS ; Windows : pwsh -File tests/install.test.ps1
wc -l plugins/*/skills/*/SKILL.md                 # chaque fichier < 150
LC_ALL=C grep -rlE "$(printf '\342\200\224|\342\200\223')" plugins docs tests .github README.md AGENTS.md install.sh install.ps1   # ne doit rien afficher
```

Le workflow `.github/workflows/checks.yml` rejoue ces contrôles à chaque push et à chaque pull
request, ainsi que les tests des installateurs sous Linux, macOS et Windows.

Une skill qui pilote un outil du kit (comme `zabctl`) décrit la version publiée : modifier
l'outil dans son dépôt, publier une release, puis seulement adapter la skill.

Messages de commit conventionnels, par exemple `docs: add <cli> to tools registry` puis
`feat(<domaine>): add <domaine> skill`.
