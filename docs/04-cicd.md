# Layer 5: GitHub Actions — CI/CD

## The rule that makes this "GitOps CI/CD" and not just "a build script"

CI's job stops at editing a file in Git. It never runs `kubectl` or
`helm install`/`upgrade` against the cluster. The moment a workflow
starts talking to the cluster directly, you've quietly reintroduced
the exact problem GitOps exists to solve — deploys that don't go
through Git, that aren't reviewable, that ArgoCD doesn't know about
and will fight with on the next reconciliation pass.

## `ci.yaml` — what runs on every PR and every push to `main`

1. **test** — installs deps, lints with `ruff`, runs `pytest`. Fails
   fast here means a broken app never gets far enough to be packaged.
2. **build-scan-push** — builds the Docker image (but doesn't push it
   yet), scans it with **Trivy** for known CVEs, uploads the results
   to GitHub's Security tab (so vulnerabilities show up right next to
   your code, not in a separate tool nobody checks), and — **only on
   an actual push to `main`**, never on a PR — logs into GHCR and
   pushes the image.
3. **update-manifest** — again, only on push to `main`: edits
   `charts/sample-app/environments/dev.yaml`'s `image.tag` to the new
   image's tag, and commits that change directly back to the repo.
   *This commit is the trigger.* ArgoCD notices it on its next
   reconciliation pass (or instantly, if you wire up a repo webhook)
   and deploys it — with zero further input from CI.

Notice the image tag is the **git short SHA**, not `latest`. `latest`
is a moving target — two different deploys could both say `latest` and
be running different code, which makes rollback and "what's actually
running in prod" unanswerable questions. A SHA-based tag is
traceable back to an exact commit, always.

## `release.yaml` — promoting to prod

Triggered by pushing a version tag (`git tag v1.2.0 && git push
--tags`). Two choices worth noticing:

- It **re-tags the already-built, already-scanned image** rather than
  rebuilding from source. Rebuilding for a "promotion" risks prod
  running slightly different bytes than what was actually tested on
  main (different base image layer pulled that day, different
  dependency resolution) — re-tagging guarantees prod runs the exact
  artifact that already passed CI.
- It **opens a pull request** (via `peter-evans/create-pull-request`)
  instead of committing directly, unlike the dev pipeline. Merging
  that PR is what actually triggers the prod deploy — a deliberate
  human approval gate. Dev auto-deploying on every merge is a feature
  (fast feedback for you); prod doing the same would be a liability.
  This asymmetry — direct-commit for dev, PR-gated for prod — is a
  real, common pattern and worth being able to explain in an
  interview: *"which environments get automatic promotion, and which
  require a human, and why"* is exactly the kind of judgment call a
  senior/staff DevOps engineer is expected to have opinions about.

## What I verified here (and what I couldn't, in this sandbox)

I ran the actual test suite and `ruff` against the sample app in this
environment — both pass. I could not execute the GitHub Actions
workflows themselves (they need to run on github.com's runners against
a real repo, secrets, and GHCR), so **the first real signal on whether
these workflow files are exactly right will be your first push to
GitHub**. If something's off (an action version, a permission), the
Actions tab's logs will point at exactly which step failed — that's
normal for a first CI setup, not a sign something's fundamentally
wrong.

## Required repo setup once you push this to GitHub

- No extra secrets needed for GHCR push — `GITHUB_TOKEN` (automatically
  provided) is enough as long as the repo's Settings → Actions →
  General → Workflow permissions is set to "Read and write
  permissions" (needed for both the GHCR push and the commit-back
  step).
- Settings → Actions → General → allow GitHub Actions to create pull
  requests (needed for `release.yaml`'s PR step).

## What's next

Layer 6 (Prometheus/Grafana/Loki) is deployed exactly like the sample
app was — as another ArgoCD Application under `gitops/argocd/apps/` —
so you'll see the app-of-apps pattern pay off again here.
