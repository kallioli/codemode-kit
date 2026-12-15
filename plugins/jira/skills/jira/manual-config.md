# Writing `.config.yml` by hand

Needed when `jira init` fails with `404` on `/rest/api/2/issue/createmeta/<KEY>/issuetypes`
(self-hosted Jira 8.5 to 8.x without that endpoint; seen on Jira Server 8.20.30). jira-cli 1.7.0
picks that endpoint for any local install above 8.4 and has no fallback.

The file holds no secret. Default path: `~/.config/.jira/.config.yml` (Windows:
`%USERPROFILE%\.config\.jira\.config.yml`), or `-c <file>` / `JIRA_CONFIG_FILE`.

## Values to look up (read-only, the user's own credentials)

| Value | Where |
|---|---|
| Issue types of the project (`id`, `name`, `subtask`) | `GET /rest/api/2/project/<KEY>` → `issueTypes[]` |
| Board `id`, `name`, `type` | `GET /rest/agile/1.0/board?projectKeyOrId=<KEY>` |
| Epic name and link fields | `GET /rest/api/2/field` → custom fields named `Epic Name` and `Epic Link` |
| Server version | `GET /rest/api/2/serverInfo` → `versionNumbers` |

## Template

```yaml
installation: Local
server: https://jira.example.com
login: user@example.com
auth_type: bearer            # personal access token; basic for user + password
timezone: Europe/Zurich
project:
  key: OPS
  type: classic
board:
  id: 80
  name: OPS board
  type: kanban
epic:
  name: customfield_10101    # Epic Name
  link: customfield_10100    # Epic Link
issue:
  types:
    - { id: "10001", name: Task, handle: Task, subtask: false }
    - { id: "10002", name: Sub-task, handle: Sub-task, subtask: true }
  fields:
    custom: []
version:
  major: 8
  minor: 20
  patch: 30
```

Then `jira me` must print the login.
