# Git workflow: save, share, review

## The words

- **Git** records snapshots of the project on your computer.
- **Commit** saves a named snapshot locally.
- **Push** uploads your commits and branch to GitHub.
- **Pull** downloads changes from GitHub into your local copy.
- **Pull request (PR)** asks to merge one branch into another. It is a review page, not an upload button.
- **Merge** accepts the PR and adds its changes to the target branch, usually `main`.
- **Pipeline / CI** is an automated set of checks that runs after a push or PR.

## A normal change

1. Pull the latest `main` so your starting point is current.
2. Create a short branch for one task, for example `docs/improve-method-notes`.
3. Edit files and review the changes on your computer.
4. Commit the changes with a short message that says what changed.
5. Push the branch to GitHub. The project is still not merged into `main`.
6. Open a PR from your branch into `main`. Describe the change and why it helps.
7. GitHub Actions runs the project checks. Fix issues on the same branch and push again; the PR updates automatically.
8. Once the PR is reviewed and checks pass, merge it. Pull the updated `main` to your computer.

Example commands:

```bash
git switch main
git pull origin main
git switch -c docs/improve-method-notes
git status
git add README.md docs/
git commit -m "docs: clarify review method"
git push -u origin docs/improve-method-notes
```

On GitHub, use **Compare & pull request** for the pushed branch, choose `main` as the base, write a short description, and create the PR.

## What happens in this repository

The workflow at `.github/workflows/project-check.yml` runs for PRs targeting `main` and pushes to `main`. GitHub provisions a temporary Windows runner, checks out the proposed code, installs Python and R, checks Python and R syntax, installs the Shiny packages, and confirms the demo dashboard responds locally on that runner. The runner is then discarded.

The workflow intentionally does not fetch Defra's live files. This makes code review repeatable when the source host is unavailable, and avoids copying data into CI artifacts. A passing workflow means the source parses and the demo app starts; it does not prove that the live source data was downloaded or that the analysis is substantively correct.

## Why use branches and PRs?

A branch keeps an unfinished change separate from the stable `main` branch. A PR shows the exact diff, gives you a place to explain the change, and runs the same checks before merging. This leaves a readable project history that recruiters and collaborators can follow.

For a solo portfolio project, you can still use this workflow: make a branch, push it, inspect the PR and checks, then merge it yourself when ready.
