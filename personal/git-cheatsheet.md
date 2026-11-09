# Git cheat sheet

Personal quick reference. Lives in `personal/`.
**Never paste a real token into this file.**

Placeholders: `<branch>`, `<file>`, `<commit>` (a SHA like `a1b2c3d`), `<user>`, `<repo>`.

---

## 1. One-time setup

| Command | What it does |
|---|---|
| `git config --global user.name "Your Name"` | Name attached to your commits |
| `git config --global user.email "you@example.com"` | Email attached to your commits (match your GitHub email) |
| `git config --global init.defaultBranch main` | New repos start on `main`, not `master` |
| `git config --global pull.rebase true` | `git pull` rebases instead of creating merge commits |
| `git config --global core.autocrlf input` | Linux/macOS/WSL: normalise line endings (use `true` on native Windows) |
| `git config --global credential.helper <helper>` | Where tokens are stored (see §2) |
| `git config --global --list` | Show all your global settings |
| `git config --list --show-origin` | Show every setting and which file it came from |

---

## 2. Authentication & personal access tokens (PATs)

GitHub no longer accepts account passwords over HTTPS. You use either a **PAT** (HTTPS)
or an **SSH key**. The easiest route is the GitHub CLI (`gh`), which manages the token for you.

### 2.1 Check what you are authenticated as

| Command | What it does |
|---|---|
| `gh auth status` | Shows the logged-in account, token type and scopes |
| `git config --get credential.helper` | Shows which helper stores your HTTPS credentials |
| `git remote -v` | Shows whether the repo uses HTTPS (`https://…`) or SSH (`git@github.com:…`) |
| `git ls-remote origin` | Quick test: works = credentials valid; `401`/`403`/prompt = expired or wrong |
| `ssh -T git@github.com` | Tests SSH auth ("Hi <user>! You've successfully authenticated") |

### 2.2 See when a classic PAT expires

GitHub returns the expiry in a response header. This prompts for the token without saving
it to shell history:

```bash
read -rsp "Token: " T; echo
curl -sI -H "Authorization: token $T" https://api.github.com/user \
  | grep -iE "^HTTP|github-authentication-token-expiration|x-oauth-scopes"
unset T
```

- `HTTP/2 200` + an expiration date → valid until that date
- `HTTP/2 401` → expired or revoked

Fine-grained tokens: check **GitHub → Settings → Developer settings → Personal access tokens**.

### 2.3 Replace an expired token

**Option A (recommended): GitHub CLI handles it**

```bash
gh auth login            # choose GitHub.com → HTTPS → "Login with a web browser"
gh auth setup-git        # makes git use gh's token for github.com
gh auth refresh -s repo,workflow   # add scopes later if a push is rejected
```

**Option B: create a new PAT manually, then clear the old stored one**

1. GitHub → Settings → Developer settings → Personal access tokens → generate a new token
   (scopes: `repo`, plus `workflow` if you push GitHub Actions files). Set an expiry.
2. Remove the stored expired credential:

   ```bash
   printf "protocol=https\nhost=github.com\n\n" | git credential reject
   ```

   Or use the OS store directly:

   | OS | Command |
   |---|---|
   | macOS | `printf "protocol=https\nhost=github.com\n\n" \| git credential-osxkeychain erase` |
   | Windows | `cmdkey /delete:git:https://github.com` (or Credential Manager → Windows Credentials) |
   | Linux (`store` helper) | edit `~/.git-credentials` and delete the github.com line |

3. Run any remote command (`git push`, `git pull`). When prompted:
   username = your GitHub username, **password = the new token**.

### 2.4 Credential helpers (where the token is kept)

| Helper | Use | Notes |
|---|---|---|
| `manager` | Windows / Git Credential Manager | Encrypted OS store, browser sign-in |
| `osxkeychain` | macOS | Keychain |
| `libsecret` | Linux desktop | GNOME keyring |
| `cache --timeout=3600` | Linux server | In memory for 1 h only, nothing on disk |
| `store` | Last resort | **Plain text** in `~/.git-credentials` |

### 2.5 SSH instead of tokens (no expiry to manage)

```bash
ssh-keygen -t ed25519 -C "you@example.com"        # accept default path, set a passphrase
cat ~/.ssh/id_ed25519.pub                         # copy → GitHub → Settings → SSH and GPG keys
ssh -T git@github.com                             # test
git remote set-url origin git@github.com:<user>/<repo>.git   # switch a repo to SSH
```

---

## 3. Create a repo locally and push it to GitHub

### 3.1 With the GitHub CLI (one command creates the remote)

```bash
cd my-project
git init
git add -A
git commit -m "chore: initial commit"
gh repo create <repo> --private --source=. --remote=origin --push
```

### 3.2 Without the CLI

1. Create an **empty** repo on github.com (no README, no .gitignore, no licence; those
   cause a conflict on first push).
2. Then:

```bash
cd my-project
git init
git add -A
git commit -m "chore: initial commit"
git branch -M main
git remote add origin https://github.com/<user>/<repo>.git
git push -u origin main          # -u links local main to origin/main for future push/pull
```

### 3.3 GitHub repo already has commits (README etc.)

```bash
git pull origin main --allow-unrelated-histories   # merge them in, resolve conflicts if any
git push -u origin main
```

### 3.4 Clone an existing repo

| Command | What it does |
|---|---|
| `git clone https://github.com/<user>/<repo>.git` | Copy a repo (HTTPS) |
| `git clone git@github.com:<user>/<repo>.git` | Copy a repo (SSH) |
| `gh repo clone <user>/<repo>` | Same, using your gh login |
| `git clone --depth 1 <url>` | Latest snapshot only (fast, no history) |

---

## 4. Daily workflow

| Command | What it does |
|---|---|
| `git status` | What changed, what's staged, which branch you're on |
| `git status -sb` | Short version |
| `git diff` | Unstaged changes |
| `git diff --staged` | Staged changes (what will be committed) |
| `git add <file>` | Stage a file |
| `git add -A` | Stage everything (new, modified, deleted) |
| `git add -p` | Stage piece by piece; review each hunk |
| `git commit -m "feat: add sample upload"` | Commit staged changes (Conventional Commits, playbook stage 04) |
| `git commit --amend` | Edit the last commit's message/content (**only if not pushed yet**) |
| `git pull` | Fetch and integrate remote changes for the current branch |
| `git push` | Send commits to the remote |
| `git fetch --all --prune` | Update knowledge of remote branches; drop deleted ones |

---

## 5. Branches

| Command | What it does |
|---|---|
| `git branch` | List local branches (`*` = current) |
| `git branch -a` | Include remote branches |
| `git switch -c <branch>` | Create a branch and switch to it |
| `git switch <branch>` | Switch branch |
| `git switch -` | Back to the previous branch |
| `git push -u origin <branch>` | Publish a new branch |
| `git merge <branch>` | Merge `<branch>` into the current branch |
| `git rebase main` | Replay your branch on top of latest main (cleaner history) |
| `git branch -d <branch>` | Delete a merged branch (`-D` forces) |
| `git push origin --delete <branch>` | Delete a remote branch |
| `git branch -vv` | Show each branch's upstream and ahead/behind counts |

**Typical feature cycle (trunk-based, stage 04):**

```bash
git switch main && git pull
git switch -c feat/tenant-export
# …work, commit…
git push -u origin feat/tenant-export
gh pr create --fill          # open a PR; merge once CI is green
git switch main && git pull && git branch -d feat/tenant-export
```

### Merge conflicts

```bash
git status                    # lists conflicted files
# edit the files: keep what you want, delete the <<<<<<< ======= >>>>>>> markers
git add <file>
git commit                    # for a merge   |   git rebase --continue  (for a rebase)
git merge --abort             # give up and go back   |   git rebase --abort
```

---

## 6. Undo things

| Situation | Command | Safe after push? |
|---|---|---|
| Discard unstaged changes in a file | `git restore <file>` | n/a (local only, **loses the changes**) |
| Unstage a file (keep changes) | `git restore --staged <file>` | n/a |
| Fix the last commit message | `git commit --amend` | No |
| Undo last commit, keep changes staged | `git reset --soft HEAD~1` | No |
| Undo last commit, keep changes unstaged | `git reset HEAD~1` | No |
| Throw away last commit and its changes | `git reset --hard HEAD~1` | No, **destructive** |
| Undo a pushed commit | `git revert <commit>` | **Yes**: adds a new commit that reverses it |
| Make local branch identical to remote | `git fetch && git reset --hard origin/main` | Destructive locally |
| Remove untracked files | `git clean -n` (preview) then `git clean -fd` | Destructive |

**Rule:** never rewrite history (`reset`, `amend`, `rebase`, force-push) on commits others
may have pulled. If you must force-push your own branch, use
`git push --force-with-lease`, which refuses if someone else pushed in the meantime.

### Recover "lost" commits

```bash
git reflog                    # every position HEAD has been in, even after reset
git switch -c rescue <sha>    # bring a lost commit back as a branch
```

---

## 7. Stash (park work temporarily)

| Command | What it does |
|---|---|
| `git stash push -m "wip: parser"` | Save uncommitted changes and clean the working tree |
| `git stash -u` | Include untracked files |
| `git stash list` | List stashes |
| `git stash pop` | Re-apply latest stash and remove it |
| `git stash apply stash@{1}` | Re-apply a specific stash, keep it in the list |
| `git stash drop stash@{1}` | Delete a stash |

---

## 8. Inspect history

| Command | What it does |
|---|---|
| `git log --oneline --graph --decorate --all` | Compact visual history of all branches |
| `git log -p <file>` | Every change to a file, with diffs |
| `git log --since="2 weeks" --author="<name>"` | Filter by date/author |
| `git log -S "function_name"` | Commits that added/removed that text |
| `git show <commit>` | One commit's details and diff |
| `git blame <file>` | Who last changed each line, and in which commit |
| `git diff main..<branch>` | What a branch changes compared to main |
| `git shortlog -sn` | Commit counts per author |

Handy alias: `git config --global alias.lg "log --oneline --graph --decorate --all"`, then `git lg`.

---

## 9. Tags & releases (stage 06: deploys are tags)

| Command | What it does |
|---|---|
| `git tag` | List tags |
| `git tag -a v1.4.0 -m "Release 1.4.0"` | Create an annotated tag on the current commit |
| `git push origin v1.4.0` | Push one tag (triggers the release workflow) |
| `git push --tags` | Push all tags |
| `git tag -d v1.4.0 && git push origin :refs/tags/v1.4.0` | Delete a tag locally and remotely |
| `git describe --tags` | Nearest tag + commits since (e.g. `v1.4.0-3-ga1b2c3d`) |
| `gh release create v1.4.0 --generate-notes` | GitHub release with auto notes |

---

## 10. Remotes

| Command | What it does |
|---|---|
| `git remote -v` | List remotes and URLs |
| `git remote add origin <url>` | Add a remote |
| `git remote set-url origin <new-url>` | Change URL (HTTPS ↔ SSH, renamed repo) |
| `git remote rename origin old-origin` | Rename a remote |
| `git remote remove <name>` | Remove a remote |
| `git push --all origin && git push --tags origin` | Mirror everything to a new remote |

---

## 11. .gitignore

| Command | What it does |
|---|---|
| `git check-ignore -v <file>` | Shows *which* rule ignores a file (or nothing if not ignored) |
| `git status --ignored` | Lists ignored files |
| `git rm -r --cached <path>` | Stop tracking a file you just added to .gitignore (keeps it on disk) |
| `git config --global core.excludesFile ~/.gitignore_global` | Personal ignores for all repos (`.DS_Store`, `.vscode/`) |

> Adding a file to `.gitignore` does **not** untrack it if it was already committed.
> Run `git rm --cached <file>` and commit.

### Committed a secret by accident

1. **Revoke/rotate the secret immediately.** Assume it's compromised once pushed.
2. Remove it from history with `git filter-repo --path <file> --invert-paths`
   (install: `pip install git-filter-repo`), then `git push --force-with-lease`.
3. Check with `gitleaks detect` (pre-commit hook in the playbook template).

---

## 12. Housekeeping

| Command | What it does |
|---|---|
| `git fetch --prune` | Remove references to deleted remote branches |
| `git branch --merged main` | Branches already merged (safe to delete) |
| `git gc` | Compress and clean the repo database |
| `git count-objects -vH` | Repo size on disk |
| `git --version` | Installed git version (keep reasonably current) |

---

## 13. Quick fixes for common errors

| Error | Cause | Fix |
|---|---|---|
| `Authentication failed` / `403` on push | Expired or under-scoped PAT | §2.3 |
| `refusing to allow ... workflow ... without workflow scope` | PAT lacks `workflow` | `gh auth refresh -s workflow` or new PAT with that scope |
| `rejected ... (fetch first)` / non-fast-forward | Remote has commits you don't | `git pull --rebase` then `git push` |
| `refusing to merge unrelated histories` | Remote was created with a README | §3.3 |
| `detached HEAD` | You checked out a commit/tag, not a branch | `git switch -c <new-branch>` to keep work, or `git switch main` |
| `Permission denied (publickey)` | SSH key missing/not added | §2.5; `ssh-add ~/.ssh/id_ed25519` |
| `fatal: not a git repository` | Not inside a repo | `cd` into it, or `git init` |
| File keeps showing despite .gitignore | Already tracked | `git rm --cached <file>` |
