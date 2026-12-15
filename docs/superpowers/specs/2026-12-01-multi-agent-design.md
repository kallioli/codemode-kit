# codemode-kit multi-agents : conception

Date : 2026-12-01
Statut : validé

## Intention

Le kit doit fonctionner avec Claude Code, Codex (OpenAI) et les autres agents qui suivent le
standard ouvert Agent Skills (agentskills.io), sans perdre l'installation en une commande là où
elle existe.

## Constats (documentation Codex, 2026-12-01)

- Skills : dossier avec `SKILL.md`, en-tête `name` et `description` obligatoires ; annexes
  autorisées. Nos skills sont déjà conformes.
- Codex lit `.agents/plugins/marketplace.json` (natif) et `.claude-plugin/marketplace.json`
  (compatible). Manifeste natif : `plugin.json` à la racine du plugin (format Agent Plugins,
  schéma `https://agent-plugins.org/schemas/1.0.0/plugin.schema.json`), skills dans `skills/`.
- Instructions de dépôt : Codex, et la plupart des autres agents, lisent `AGENTS.md`.
- Agents sans catalogue : skills dans `~/.agents/skills/` ou `.agents/skills/`.

## Approches

| Option | Arbitrage |
|---|---|
| **A. Structure actuelle + manifestes neutres (retenue)** | Peu de changements, rien de cassé pour Claude Code ; deux manifestes par plugin à garder synchronisés. |
| B. Skills à plat dans `skills/` | Le plus universel, mais perd l'installation et la mise à jour en une commande. |
| C. Installateur multi-agents | Par-dessus A. Recherche faite le 2026-12-01 : `install.sh` et `install.ps1` détectent les agents et branchent le kit (catalogue Claude Code, liens dans `~/.agents/skills/`) avec `git` seul, sans dépendance à une forge ; exception assumée à la règle Rust (code d'appel uniquement) ; `gh skill` et `skills` (Vercel Labs) restent facultatifs ; aucun développement ; voir `docs/tools.md`. |

## Changements (A)

1. `.agents/plugins/marketplace.json` : catalogue natif Codex, mêmes plugins, sources locales
   `./plugins/<nom>`.
2. `plugins/<nom>/plugin.json` au format Agent Plugins (`$schema`, `name`, `version`,
   `description`, `author`, `license: MIT`, `repository`), identique en nom, version et
   description à `.claude-plugin/plugin.json`.
3. `LICENSE` MIT à la racine.
4. `AGENTS.md` devient la référence des instructions du dépôt. `CLAUDE.md` n'est pas versionné
   (règle de l'auteur) : un contributeur sous Claude Code en crée un local avec `@AGENTS.md`.
5. Skills neutres vis-à-vis de l'agent : plus de consigne propre à Claude Code sans
   alternative ; contrôles portables (pas de `grep -P`, validation JSON sans dépendance).
6. `new-tool` : les deux manifestes et les deux catalogues sont obligatoires et comparés.
7. README : installation pour Claude Code, Codex et les autres agents.

## Validation

- `claude plugin validate` sur le catalogue et chaque plugin.
- Comparaison des noms, versions et descriptions entre les deux formats.
- Codex 0.172.0 installé sur le poste : `codex plugin marketplace add` sur le dépôt local,
  les plugins et skills doivent être listés.
