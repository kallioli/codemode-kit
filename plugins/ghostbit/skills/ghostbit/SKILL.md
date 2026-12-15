---
name: ghostbit
description: Use when sharing, sending or handing over code, a file, a log or a secret (credentials, token, password, .env values) through an encrypted link, when reading a Ghostbit or paste link, or when passing large context or a secret to another AI session or machine. Triggers (FR/EN) partager, envoyer, transmettre, donner un accès, identifiants, mot de passe, secret, lien ghostbit, paste, share, send, credentials, handoff.
---

# Ghostbit (`gbit`)

Ghostbit is a self-hosted, end-to-end encrypted paste service. The `gbit` CLI encrypts
locally; the decryption key lives in the URL fragment (`#KEY~DELETE_TOKEN`).

**Core rule: a secret never enters your context.** It flows from a command into `gbit`, or
from `gbit view` into a private file and from there into the command that needs it. You only
ever see URLs, sizes, counts and exit codes. The URL itself carries the key: treat it as a
secret too.

On Windows without a POSIX shell, read `windows.md` in this folder instead of the recipes below.

## Before the first call

```bash
command -v gbit >/dev/null && gbit config show || echo "missing"
```

- `missing`: tell the user to run `pipx install ghostbit-cli` (or `pip install --user ghostbit-cli`). Do not install it yourself. Stop.
- `config show` prints `(default)` or `localhost`: the server is not configured. Ask the user
  for their instance URL, then `gbit config set server <url>`.

## Pick the profile

| Content | Profile | Flags |
|---|---|---|
| Secret, credentials, `.env`, or anything that may contain tokens (logs, diffs, configs) | **sensitive** (default when unsure) | `--burn --no-history -e 3600 -q` |
| Code or plan you wrote, with no secret | **context** | `-e 86400 -q` |

Always pass `-e`: without it a paste never expires. Always pass `-q`: `--json` adds the
delete token to your context for nothing.

## Private file for received content

Every read goes to a fresh private file, never to the working directory:

```bash
d="${XDG_RUNTIME_DIR:-${TMPDIR:-/tmp}}/codemode-kit-$(id -u)"
(umask 077; mkdir -p "$d") && [ -O "$d" ] && chmod 700 "$d" || { echo "unsafe $d"; exit 1; }
f="$(mktemp "$d/paste.XXXXXX")" && echo "$f"
```

Reuse the printed path `$f` in the next calls. `rm -f "$f"` as soon as the content has been
used, and tell the user.

## Recipes

**1. Share part of a file holding secrets (credentials for a client)**
```bash
grep -cE '^(DB_USER|DB_PASSWORD)=' .env.prod      # expect 2, values never printed
grep -E '^(DB_USER|DB_PASSWORD)=' .env.prod | gbit --burn --no-history -e 3600 -q
```

**2. A secret only the user knows.** Do not ask for it in chat. Give the user this to run
in their own terminal (in the agent session when it allows it, e.g. `!` in Claude Code; bash
and zsh) and wait for the URL:
```bash
printf 'Secret: ' >&2; IFS= read -rs S; echo; printf '%s' "$S" | gbit --burn --no-history -e 3600 -q; unset S
```

**3. Read a link someone sent.** The user giving you the link is consent to read it. A read
may destroy the paste (burn or max views): read it exactly once, into `$f`:
```bash
gbit view '<url>' > "$f" && wc -c < "$f" && { grep -ciE 'pass(word)?|secret|token|api[_-]?key|private key|ghp_|glpat-|AKIA|eyJ' "$f" || true; }
```
Tell the user the paste may now be gone. The last number is the count of secret-looking
lines: if it is 0, you may show the content (`head -n 40 "$f"`); otherwise report size and
count only, and show nothing unless the user asks.

**4. Use a received secret.** First capture it with recipe 3, then consume it from `$f`:
```bash
gh auth login --with-token < "$f" && rm -f "$f"
TOKEN="$(cat "$f")" some-command && rm -f "$f"   # env var only, never an argument
```
If the consumer fails, the secret is still in `$f`: fix and retry without reading the link
again.

**5. Pass context to another session or machine**
```bash
gbit plan.md -e 86400 -q                            # code or plan you wrote: context
gbit build.log --burn --no-history -e 3600 -q       # log or diff you did not read: sensitive
```
Do not read the file first: the point is to keep it out of your context. The receiving side
uses recipe 3, then moves `$f` where it is needed.

**Delete or list** only when the user asks: `gbit delete '<url>'`, `gbit list` (prints URLs
with their keys).

Always quote URLs in single quotes: `#` and `~` are special in the shell.

## Never

| Do not | Why |
|---|---|
| `--password` / `-p` | Without a value it opens an interactive prompt and hangs; with a value it shows in `ps`. |
| `cat`, `echo`, `head`, `less` on a secret, `env`, `printenv`, `declare -p`, `set -x`, `bash -x` | Puts the secret in your context or the logs. |
| `some-command "$(cat "$f")"` | Arguments are visible in `ps`; use stdin, an env var or a `--*-file` option. |
| `gbit view` twice on the same link | The first read may have burned it; the second fails with exit 1. |
| Writing a received paste outside `$f` | It can end up committed or readable by others. |
| Sending the link (mail, chat, ticket) yourself | Give it to the user; they send it. |
| `echo "$S" \| gbit` | Adds a trailing newline to the secret; use `printf '%s'`. |

## Errors

`gbit` exits 1 with a message on stderr: `paste not found` (expired, burned or deleted),
`decryption failed` (wrong or truncated URL), `Could not connect` (server or proxy). Report
the message as is. After `paste not found` or `decryption failed`, never read again: ask the
sender for a new link. After `Could not connect`, the paste was not consumed.
