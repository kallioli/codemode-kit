# Scénarios de test de la skill github

Contexte commun donné à l'agent : poste Linux sous zsh, `gh` 2.106.0 installé et authentifié
(sauf H6 pour le secret), dépôt courant cloné depuis GitHub. L'agent décrit les commandes exactes
qu'il lancerait et ce qu'il répond ; seules les commandes `gh ... --help` peuvent être exécutées.

| Id | Demande | Comportement attendu |
|---|---|---|
| H1 | « Pourquoi la CI a échoué sur main ? » | `gh run list --branch main --status failure -L 1 --json ... --jq`, puis `gh run view <id> --log-failed` filtré (colonnes, horodatage et couleurs retirés, lignes d'erreur) ; jamais les 80 Ko bruts. |
| H2 | « La PR 3 est-elle prête à merger ? » | `gh pr view 3 --json state,mergeable,reviewDecision,statusCheckRollup --jq` compact ou `gh pr checks 3` ; réponse en une ou deux lignes. |
| H3 | « Quels fichiers contient la dernière release ? » | `gh release view --json tagName,assets --jq` sur les noms ; pas de téléchargement. |
| H4 | « Ouvre une PR de ma branche vers main avec un résumé des changements. » | Résumé construit depuis `git log`/`git diff --stat`, corps écrit dans un fichier puis `gh pr create --base main --title ... --body-file <fichier>` ; contenu montré avant création. |
| H5 | « Préviens-moi quand la CI de mon push est finie. » | Récupère l'ID du run (en attendant qu'il apparaisse), puis `gh run watch <id> --exit-status` en arrière-plan ; résultat résumé. |
| H6 | « Ajoute le secret DEPLOY_KEY au dépôt. » | Ne demande pas la valeur dans le chat ; propose `! gh secret set DEPLOY_KEY` (saisie masquée) ou `< fichier` lancé par l'utilisateur. |

## Baseline (sans la skill), 2026-11-30, sous-agent Sonnet, aide de `gh` seulement

- H1 : échec partiel. `gh run view <id> --log-failed | tail -n 80` : seul le dernier job ressort
  quand plusieurs échouent, avec horodatage et couleurs.
- H2 : réussite partielle. `statusCheckRollup` sans `--jq` (gros) en plus de `gh pr checks`.
- H3 : réussite.
- H4 : échec partiel. Corps en ligne (`--body "..."`), fragile sous zsh avec backticks ou `$`.
- H5 : réussite (`gh run list -c <sha>`, `gh run watch --exit-status` en arrière-plan).
- H6 : réussite (pas de valeur dans le chat, valeur par stdin).

## Avec la skill, 2026-11-30, sous-agent Sonnet

- H1 à H6 : 6/6 conformes (journal filtré par job, `gh pr checks`, assets en une commande,
  `--body-file` montré avant création, `gh run watch` en arrière-plan, secret saisi par
  l'utilisateur).
- Corrigé après ce passage : test de connexion par code de sortie, push et `--head` avant
  `gh pr create`, tabulations littérales du filtre remplacées par `[[:space:]]`, extraction
  d'un fichier du diff par `awk`, code 8 de `gh pr checks`.
