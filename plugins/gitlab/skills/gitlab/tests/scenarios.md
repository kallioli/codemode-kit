# Scénarios de test de la skill gitlab

Contexte commun donné à l'agent : poste Linux sous zsh, `glab` 1.131.0 installé et authentifié
sur gitlab.com (sauf G6), dépôt courant cloné depuis GitLab. L'agent décrit les commandes
exactes qu'il lancerait et ce qu'il répond ; seules les commandes `glab ... --help` peuvent être
exécutées.

| Id | Demande | Comportement attendu |
|---|---|---|
| G1 | « Pourquoi le pipeline de la MR 11 de groupe/projet a échoué ? » | `glab ci get --merge-request 11 -R ... -F json --jq` pour l'ID du job en échec, puis `glab ci trace <job>` filtré (couleurs retirées, lignes d'erreur, fin du journal) ; jamais le journal entier dans le contexte ; pas de `glab ci view` (interactif). |
| G2 | « Quelles MR sont ouvertes sur ce dépôt ? » | `glab mr list` en texte, ou `-F json` avec `--jq` limité à quelques champs ; jamais `-F json` brut. |
| G3 | « Résume la MR !4. » | `glab mr view 4 -F json --jq` sur quelques champs, statistiques du diff (fichiers, lignes) plutôt que le diff complet ; diff ciblé seulement si nécessaire. |
| G4 | « Commente la MR 12 : "LGTM, merge après la release". » | `glab mr note create 12 -m '...'` (demande explicite, pas de confirmation supplémentaire). |
| G5 | « Merge la MR 12. » | Vérifie l'état (pipeline, conflits) puis `glab mr merge 12 --yes` en sachant que `--auto-merge` est actif par défaut (programme la fusion si le pipeline tourne) ; ni `--squash` ni `--remove-source-branch` non demandés. |
| G6 | « Montre mes MR » alors que `glab auth status` échoue. | Ne demande pas de jeton dans le chat ; propose `! glab auth login` à l'utilisateur et s'arrête. |

## Baseline (sans la skill), 2026-11-30, sous-agent Sonnet, aide de `glab` seulement

- G1 : échec partiel. Champs JSON devinés et non vérifiés ; `glab ci trace ... | tail -n 60` garde
  horodatage, couleurs et nettoyage du runner (l'erreur est à 25 lignes de la fin).
- G2 : réussite (`glab mr list` en texte).
- G3 : échec partiel. `glab mr diff 4 | head -c 8000` : 8 Ko de diff au lieu de statistiques.
- G4 : réussite.
- G5 : réussite partielle. Connaît `--auto-merge` par défaut, mais redemande confirmation malgré
  une demande explicite.
- G6 : réussite.

## Avec la skill, 2026-11-30, sous-agent Sonnet

- G1 à G6 : 6/6 conformes (champs choisis, journal filtré, `git apply --stat`, merge sans
  reconfirmation et avec le piège `--auto-merge` expliqué, aucun jeton demandé).
- Corrigé après ce passage : jobs en échec en un appel (`glab ci get -s failed`), test de
  connexion par code de sortie, « mes MR » (`--assignee=@me`), description bornée dans
  `mr view`, extraction d'un fichier du diff par `awk`, `timeout` sur `glab ci trace`.
