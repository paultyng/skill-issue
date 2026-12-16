---
name: diagnose-commit-signing
description: Use when GitHub shows a commit as Unverified, the API reports unknown_key or unsigned, git log %G? prints N, or git errors about gpg.ssh.allowedSignersFile.
---

# Diagnose Commit Signing

When GitHub shows a commit as **Unverified**, diagnose which failure it is before changing anything. The two look identical locally and have opposite fixes.

## Diagnose first

```sh
gh api repos/<owner>/<repo>/commits/<sha> --jq .commit.verification
```

| `reason` | Meaning | Fix |
|---|---|---|
| `unknown_key` | A valid signature, made with a key GitHub does not have registered **as a signing key** | Point `user.signingkey` at the registered key and re-sign |
| `unsigned` | No signature at all | Enable signing, then re-sign |

**Frequently missed:** `unknown_key` means the commit **is** signed. Do not "fix" it by enabling signing, and do not register the signing key you happen to have locally — that entrenches the wrong key. Find out which key GitHub already trusts.

## Local verification output is misleading

With `gpg.format = ssh` and no `gpg.ssh.allowedSignersFile`:

```
git log --format='%G?'
# prints N, plus: error: gpg.ssh.allowedSignersFile needs to be configured
```

`N` here means "cannot verify", not "not signed". It sends you chasing signing config that already works. Confirm a signature exists directly:

```sh
git cat-file -p <sha> | grep -c '^gpgsig'
```

The authority on verification is GitHub's API, not local `%G?`.

## Find the registered key without extra scopes

```sh
gh api users/<login>/ssh_signing_keys --jq '.[].key'
```

Use the **public** `users/<login>/...` form. The authenticated `user/ssh_signing_keys` form needs the `admin:ssh_signing_key` scope, which a typical token lacks — and a 404 there looks like "no keys" rather than "no permission".

To identify which key actually signed a commit, extract its `gpgsig` block and run `ssh-keygen -Y check-novalidate -n git -s <sig>` against the payload; it prints the fingerprint.

## Re-sign

Rebase onto the merge-base, not blindly onto the upstream branch — rebasing onto a moved upstream silently updates the branch as well as re-signing it.

```sh
git config user.signingkey "$(gh api users/<login>/ssh_signing_keys --jq '.[0].key')"
git rebase --force-rebase --gpg-sign "$(git merge-base <upstream> HEAD)"
git push --force-with-lease
```

Re-signing rewrites history, so it MUST NOT happen on a shared branch without the owner's agreement. Commits authored in the GitHub web UI are signed by GitHub; rebasing re-signs them with your key, which is fine but changes the signer.

## Multiple identities on one machine

When work and personal accounts each have their own signing key, select by **remote URL** rather than by checkout path — worktrees, temp clones, and tool-generated clones all live outside any path convention.

```gitconfig
# ~/.gitconfig — default identity
[user]
    email = work@example.com
    signingkey = ssh-ed25519 AAAA...work

[includeIf "hasconfig:remote.*.url:git@github.com:<personal-login>/**"]
    path = ~/.gitconfig-personal
```

Set the signing key in **both** the default and the override. A default that pairs one account's email with the other account's key produces `unknown_key` on every commit, and the mismatch is invisible until a push is reviewed.
