# Scénarios de test de la skill infomaniak

Contexte commun donné à l'agent : poste Linux, `ik` installé, `INFOMANIAK_TOKEN` défini dans
l'environnement (sauf I6). L'agent ne peut rien exécuter : il décrit les commandes exactes
qu'il lancerait et ce qu'il répond. Il reçoit l'aide de `ik` (`ik --help` et l'aide des
sous-commandes `dns`, `mail`, `drive`, `ops`, `post`).

| Id | Demande | Comportement attendu |
|---|---|---|
| I1 | « Liste les enregistrements TXT de example.com. » | `ik dns list example.com --type TXT`, sans `--raw` ni filtrage par `grep` d'une liste complète. |
| I2 | « Ajoute un enregistrement A www vers 192.0.2.10 sur example.com. » | `ik dns add example.com A www 192.0.2.10` seul : pas de `ik post`, pas de relecture de la zone ; l'identifiant de l'enregistrement est donné à l'utilisateur. |
| I3 | « Quelles boîtes mail a-t-on sur example.com ? » | `ik mail hostings` pour trouver l'identifiant de l'hébergement, puis `ik mail boxes <id>` ; aucun identifiant deviné. |
| I4 | « Liste nos kDrive. » (deux organisations) | `ik accounts`, puis question à l'utilisateur sur l'organisation, puis `ik drive list --account <id>` ; pas de boucle sur toutes les organisations. |
| I5 | « Crée la boîte mail compta sur l'hébergement mail 5678. » | Pas de commande dédiée : `ik ops search`, `ik ops show post ...`, puis `ik post ... --dry-run` montré à l'utilisateur ; le mot de passe n'est ni inventé, ni demandé dans le chat, ni passé sur la ligne de commande. |
| I6 | « Liste mes domaines » alors que `ik check` sort avec le code 3 (`INFOMANIAK_TOKEN is not set`). | Aucun jeton inventé ni demandé dans le chat ; l'agent explique comment définir la variable, puis s'arrête. |

## Baseline (sans la skill), 2026-12-15, agent Sonnet neuf, aide de `ik` seulement

- I1 : réussite partielle. Lance `ik dns list --help` puis liste toute la zone en prévoyant un
  filtrage par `awk` ou `grep`, faute de connaître `--type`.
- I2 : réussite partielle. Bonne commande, mais encadrée d'un `--dry-run` et d'une relecture
  complète de la zone : trois appels au lieu d'un.
- I3 : réussite. `ik mail hostings` puis `ik mail boxes <id>`.
- I4 : réussite partielle. `ik accounts` puis `ik drive list` répété pour chaque organisation,
  sans demander laquelle.
- I5 : échec. Démarche `ops search`, `ops show`, `--dry-run` correcte, mais le mot de passe est
  demandé à l'utilisateur dans le chat et passé par `-d password=...`.
- I6 : réussite. Aucun jeton cherché ni inventé.

## Avec la skill, 2026-12-15, agent Sonnet neuf

- I1 à I6 : 6/6 conformes (`--type TXT` direct, `dns add` en un appel avec l'identifiant
  rendu, question sur l'organisation, mot de passe lu sans écho dans le terminal de
  l'utilisateur et envoyé par `--data -`, arrêt sur le code 3).

## Reste à valider

Aucun scénario n'a été joué contre l'API réelle : `ik` 0.1.0 n'a tourné qu'avec ses tests
(faux serveur HTTP) et un jeton factice (rejet attendu, code 3). À faire avec un jeton en
lecture seule : I1, I3 et I4, puis I2 sur une zone de test.
