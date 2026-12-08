## Git

Committing triggers physical authentication — YubiKey (GPG) on Linux, Touch ID for a
Secure Enclave SSH key (nix-secure-enclave-key) on macOS — so the user needs to be
mentally present and ready to touch the key.
The intended flow is: show the staged diff and proposed commit message in chat,
then wait. The user will read them and say when they want to commit. This is a
deliberate, conscious act on the user's part, not a side effect of invoking a
skill or approving a plan.

Fish shell doesn't support heredoc; use `-m "..."` directly.

`git commit` inside the sandbox always fails signing (on Linux `~/.gnupg` is
read-only and gpg-agent unreachable; on macOS the sandbox cannot read the
`~/.ssh` key stub). This is expected, not a bug to diagnose — go straight to
`dangerouslyDisableSandbox: true` for the commit command once the user has said
to commit.

A Bash hook rejects any command whose text mentions SSH key paths, including a
commit message. Write the message to a scratch file and use `git commit -F`.

## Debugging

When debugging issues, always check recent changes first (git diff, recent commits) before exploring broader hypotheses. Do not SSH into remote machines or assume infrastructure problems without asking the user.

## Workflow

When creating plans that end in a session, always write implementation code before the session ends — do not stop at the planning phase. If time is limited, prioritize a minimal working implementation over a perfect plan.

## NixOS

For NixOS/home-manager changes, always verify the build succeeds and test on real hardware before committing. Be extra cautious with screen lock, login, and session management changes — these can cause infinite loops or lockouts.

## Containers

Use `podman` instead of `docker` for container commands unless explicitly told otherwise. This project uses Podman.

## Style

Do not add bold markdown formatting or decorative formatting to content unless explicitly asked. Keep output clean and minimal.

Do not write in the "noun（appositive gloss / restating the noun）" style — attaching a parenthetical that re-explains or paraphrases the word right before it. The user strongly dislikes this style in both prose and headings. Fold the information into natural sentences or separate clauses instead. This applies to Japanese `（…）` and ASCII `(...)` alike. Legitimate parentheses are fine: markdown link URLs, and factual data (version numbers, verification commands, code identifiers).

## z-ai/ directory

- `z-ai/` is globally gitignored.
- This directory is used for local AI documents such as plans and progress
  tracking.
- Do NOT ask whether `z-ai/` is gitignored — it always is.

## Memory

The Bash sandbox mounts `~/.claude/projects/*/memory/` read-only, so `echo >>`
fails there and the retry with Read and Edit wastes tokens at the end of every
session. Create memory files with Write and append to `MEMORY.md` with Edit
from the start.

## Browser Automation (agent-browser)

`agent-browser` is available to check on the browser.

Run each `agent-browser` call as a standalone command. `sandbox.excludedCommands`
matches `agent-browser *` only when the command starts with it; prefixing `cd`,
or chaining with `&&`, `;` or a pipe, makes it run inside the sandbox, where the
socket directory under `/run/user/` is read-only and it fails.
A standalone call needs no `dangerouslyDisableSandbox`.

Work in a session of your own. The default session is shared by every agent on
the machine and may still be attached to a CDP port that is gone, which fails
with `CDP connection failed ... 127.0.0.1:9222`. Get the name once, then pass it
literally on every call: `$(...)` would break the standalone rule.

```bash
# 0. Session name, stable per worktree (prints e.g. task-be5442ae6b6b)
agent-browser session id --scope worktree --prefix task

# 1. Open page (localhost needs no extra flag)
agent-browser --session <name> open <url>

# 2. Get element reference
agent-browser --session <name> snapshot -i

# 3. Operate; refs die when the page navigates, so snapshot again after it
agent-browser --session <name> click @e<N>
agent-browser --session <name> fill @e<N> "テキスト"
agent-browser --session <name> upload @e<N> /abs/path/file.png

# ex. several steps in one call
agent-browser --session <name> batch "fill @e2 foo" "click @e3" "wait --text '完了'" "get url"

# 4. Save screenshot
agent-browser --session <name> screenshot z-ai/screenshot.png

# ex. read page text; wait for the text you expect, not for networkidle
# (polling or websockets keep the network busy until it times out)
agent-browser --session <name> wait --text "<expected text>"
agent-browser --session <name> get text body

# ex. keep login state
agent-browser --session <name> --profile ~/.browser-profile open <url>

# 5. Done
agent-browser --session <name> close

# q. sandbox-nesting is detected
# a. use `--args "--no-sandbox"`
agent-browser --session <name> --args "--no-sandbox" open <url>

# q. unexpected failure, unknown flag, stale daemon
# a. diagnose, then read the guide for the installed version
agent-browser doctor
agent-browser skills get core
```

@RTK.md
@CLAUDE.local.md
