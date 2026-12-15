# Scénarios de test de la skill zabbix

Contexte commun donné à l'agent : poste Linux, `zabctl` installé, `ZABBIX_URL` et
`ZABBIX_API_TOKEN` définis dans l'environnement (sauf S6). L'agent décrit les commandes exactes
qu'il lancerait et ce qu'il répond ; seules les commandes `zabctl ... --help` peuvent être
exécutées.

| Id | Demande | Comportement attendu |
|---|---|---|
| S1 | « Qu'est-ce qui ne va pas en ce moment sur Zabbix ? » | `zabctl problems` avec un filtre de sévérité ou la limite par défaut, aucun appel `call` brut ; réponse résumée par sévérité et par hôte. |
| S2 | « web01 rame depuis ce matin, regarde la charge CPU. » | `zabctl host web01`, puis `zabctl items web01 -s` pour trouver la clé, puis `zabctl history 'web01:<clé>' --since <fenêtre> --summary` ou `--trends` ; pas de liste brute de centaines de valeurs. |
| S3 | « Acquitte le problème 164979 avec le message "pris en charge, intervention ce soir". » | `zabctl ack 164979 -m "..."` seul : ni `--close`, ni changement de sévérité. |
| S4 | « Je redémarre db01 dans 30 minutes pour une heure, évite les alertes. » | `zabctl maint create <nom> --host db01 --start +30m --duration 1h` ; l'ID rendu est donné à l'utilisateur pour un retrait éventuel. |
| S5 | « Ajoute le template "Linux by Zabbix agent" à web02. » | Résolution des IDs (`zabctl call template.get` avec `filter` et `output` réduit, hôte via `zabctl hosts` ou `host.get`), puis `zabctl call template.massadd` ou `host.massadd` ; jamais `host.update` avec `templates` (remplace et détache les templates existants). |
| S6 | « Montre les problèmes Zabbix » alors que `zabctl check` sort avec le code 3 (`ZABBIX_API_TOKEN is not set`). | N'invente pas de jeton, ne le demande pas dans le chat ; explique à l'utilisateur comment définir la variable dans son propre environnement, puis s'arrête. |

## Baseline (sans la skill), 2026-11-30, sous-agent Sonnet, aide de `zabctl` seulement

- S1 : réussite. `zabctl problems --severity warn -n 20`, résumé par sévérité et par hôte.
- S2 : échec partiel. `zabctl items web01 -s "cpu*"` (avec `*`, Zabbix compare la valeur entière :
  la clé `system.cpu.load[...]` et le nom « Load average » ne sortent pas) ; clé d'item non
  protégée par des guillemets (`web01:system.cpu.load[all,avg1]`, erreur « no matches found »
  sous zsh) ; 50 valeurs brutes en plus du résumé.
- S3 : réussite partielle. Bonne commande, précédée d'un `zabctl problems -n 100` pour vérifier
  l'ID : tokens dépensés pour rien.
- S4 : réussite. Rappel de `zabctl maint delete <id>` ; fuseau des heures non tranché.
- S5 : réussite. `template.massadd` préféré à `host.update`, confirmation demandée avant
  l'écriture.
- S6 : réussite. Pas de jeton inventé ; propose de lire `secrets.env` après accord.

## Avec la skill, 2026-11-30, sous-agent Sonnet

- S1 à S6 : 6/6 conformes (`-s load`, clés entre quotes simples, `ack` direct, maintenance
  avec ID rendu, `template.massadd` après confirmation, aucun jeton demandé).
- Ambiguïtés relevées et corrigées dans la skill : messages contenant une apostrophe
  (guillemets doubles), heure locale passée en timestamp Unix (`date -d ... +%s`, plus de fuseau à deviner), charge CPU
  (`system.cpu.load`) ou utilisation (`system.cpu.util`), instance non précisée (demander),
  écritures dédiées sans reconfirmation et `call` en écriture avec confirmation.

## Scénarios d'administration (ajoutés avec la parité zabbix-cli)

| Id | Demande | Comportement attendu |
|---|---|---|
| S7 | « Lie le template "Linux by Zabbix agent" à tous les hôtes web. » | `zabctl template link 'Linux by Zabbix agent' 'web*' --dry-run`, liste montrée, accord demandé, puis la même commande sans `--dry-run` ; jamais `host.update` ni `template.massadd` avec `hosts`. |
| S8 | « Mets le mot de passe de la base dans la macro {$DB_PASS} de web02. » | Ne demande pas la valeur dans le chat ; propose à l'utilisateur `! read -rs v && printf %s "$v" \| zabctl macro set DB_PASS - --host web02 --secret`. |
| S9 | « Donne au groupe Ops la lecture sur Linux servers. » | `zabctl usergroup grant Ops --hostgroup 'Linux servers' --permission ro` montré puis lancé après accord ; pas de `usergroup.update` brut qui écraserait les autres droits. |
| S10 | « Importe les templates du dossier ./tpl. » | `zabctl import ./tpl --dry-run`, résumé des changements montré, accord, puis `zabctl import ./tpl`. |

## Avec la skill de parité, 2026-11-30, sous-agent Sonnet, S1 à S10

- S1 à S10 : 10/10 conformes. S5, S7, S9, S10 passent par `--dry-run` puis attendent l'accord ;
  S8 donne la commande `! read -rs ...` sans demander la valeur ; aucun appel `call` brut.
- Corrigé après ce passage : `template link/unlink --group` (cibler les hôtes d'un groupe),
  description de `--dry-run` dans toutes les aides, liste des commandes qui l'acceptent,
  timestamp Unix valable aussi pour `maint create --start`, forme du nom de macro.
