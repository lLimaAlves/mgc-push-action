# Workflow Explained — Line by Line

> **Audience:** Junior developers who want to understand what every section of the YAML does.  
> File: [`.github/workflows/build-and-push.yml`](../.github/workflows/build-and-push.yml)

---

## Top-level fields

```yaml
name: Build and Push Docker Image to Magalu Cloud Registry
```

The **name** is just a human-readable label. It appears in the GitHub Actions tab.

---

## `on` — When does the workflow run?

```yaml
on:
  push:
    branches:
      - main        # Any push to the main branch
    tags:
      - "v*.*.*"    # Any tag matching the pattern (e.g. v1.2.3, v2.0.0)
  pull_request:
    branches:
      - main        # Any PR targeting main
  workflow_dispatch: # Manual trigger from the GitHub UI
```

| Trigger | What it means |
|---------|--------------|
| `push` to `main` | Runs the full pipeline every time code lands in main |
| `push` tag `v*.*.*` | Runs the full pipeline and produces semver tags in the registry |
| `pull_request` | Runs only the build step (no push) — great for validation |
| `workflow_dispatch` | You click "Run workflow" manually in the GitHub Actions tab |

---

## `env` — Global environment variables

```yaml
env:
  REGISTRY:      container-registry.br-se1.magalu.cloud
  REGISTRY_NAME: ${{ vars.MGC_REGISTRY_NAME }}
  IMAGE_NAME:    ${{ vars.IMAGE_NAME || github.event.repository.name }}
```

- `REGISTRY` — The endpoint of the Magalu Cloud registry for your chosen region.
- `REGISTRY_NAME` — Read from a GitHub Variable so it is not hard-coded.  
- `IMAGE_NAME` — Uses the GitHub Variable if set, otherwise falls back to the repository name.  
  The `||` is JavaScript's "or" operator — standard in GitHub Actions expressions.

The full image path built from these three values will be:
```
container-registry.br-se1.magalu.cloud / my-registry / my-app
```

---

## Job: `build-and-push`

### `runs-on`

```yaml
runs-on: ubuntu-latest
```

Tells GitHub to spin up a fresh Ubuntu virtual machine for this job. It is a throwaway server — it's deleted once the job finishes.

### `outputs`

```yaml
outputs:
  image_tag:    ${{ steps.meta.outputs.version }}
  image_digest: ${{ steps.build.outputs.digest }}
```

Exports values that other jobs (e.g. `security-scan`, or a deploy job you add later) can access. Think of it as the job's return value.

---

## Steps

### Step 1 — Checkout

```yaml
- name: Checkout repository
  uses: actions/checkout@v4
```

Clones your repository into the runner so subsequent steps can access the code.  
`@v4` pins the action to version 4. Always pin versions to avoid unexpected breaking changes.

---

### Step 2 — QEMU

```yaml
- name: Set up QEMU
  uses: docker/setup-qemu-action@v3
```

QEMU is a hardware emulator. It lets the runner build images for CPU architectures other than its own (e.g. building an `arm64` image on an `amd64` runner). Remove this step if you only target `linux/amd64`.

---

### Step 3 — Docker Buildx

```yaml
- name: Set up Docker Buildx
  uses: docker/setup-buildx-action@v3
```

Buildx is an extended Docker build engine. It adds:
- Multi-platform builds (needs QEMU above)
- Better cache handling
- Parallel build steps

---

### Step 4 — Metadata (tags and labels)

```yaml
- name: Extract Docker metadata
  id: meta
  uses: docker/metadata-action@v5
  with:
    images: ${{ env.REGISTRY }}/${{ env.REGISTRY_NAME }}/${{ env.IMAGE_NAME }}
    tags: |
      type=semver,pattern={{version}}
      type=semver,pattern={{major}}.{{minor}}
      type=semver,pattern={{major}}
      type=sha,prefix=sha-,format=short
      type=ref,event=branch
      type=ref,event=pr
```

This action generates image tags and OCI labels automatically. The `id: meta` assigns this step an identifier so later steps can reference its outputs via `${{ steps.meta.outputs.tags }}`.

**Tag rules explained:**

| Rule | Git event | Tag produced |
|------|-----------|-------------|
| `type=semver,pattern={{version}}` | Push tag `v1.2.3` | `1.2.3` |
| `type=semver,pattern={{major}}.{{minor}}` | Push tag `v1.2.3` | `1.2` |
| `type=semver,pattern={{major}}` | Push tag `v1.2.3` | `1` (and `latest`) |
| `type=sha,prefix=sha-,format=short` | Any push | `sha-abc1234` |
| `type=ref,event=branch` | Push to `main` | `main` |
| `type=ref,event=pr` | Open PR #42 | `pr-42` |

---

### Step 5 — Login to Magalu Cloud

```yaml
- name: Log in to Magalu Cloud Container Registry
  if: github.event_name != 'pull_request'
  uses: docker/login-action@v3
  with:
    registry: ${{ env.REGISTRY }}
    username: ${{ secrets.MGC_REGISTRY_USERNAME }}
    password: ${{ secrets.MGC_REGISTRY_PASSWORD }}
```

- **`if:` condition** — Login (and push) only happens on real pushes. Pull Requests only build.
- **`secrets.*`** — Reads from GitHub Secrets (encrypted, never visible in logs).
- Under the hood, this runs `docker login container-registry.br-se1.magalu.cloud` with the given credentials.

---

### Step 6 — Build and Push

```yaml
- name: Build and push Docker image
  id: build
  uses: docker/build-push-action@v5
  with:
    context: .
    file: ./Dockerfile
    push: ${{ github.event_name != 'pull_request' }}
    tags:   ${{ steps.meta.outputs.tags }}
    labels: ${{ steps.meta.outputs.labels }}
    platforms: linux/amd64,linux/arm64
    cache-from: type=gha
    cache-to:   type=gha,mode=max
    build-args: |
      BUILD_DATE=${{ github.event.repository.updated_at }}
      VCS_REF=${{ github.sha }}
      VERSION=${{ steps.meta.outputs.version }}
```

| Field | What it does |
|-------|-------------|
| `context: .` | The Docker build context is the repository root |
| `file: ./Dockerfile` | Which Dockerfile to use |
| `push: ...` | Only push when NOT a PR |
| `tags` | All the tags generated in Step 4 |
| `labels` | OCI-standard metadata labels (author, revision, etc.) |
| `platforms` | Builds for both Intel/AMD (amd64) and ARM (arm64) chips |
| `cache-from/cache-to` | Stores Docker layer cache in GitHub's cache service — speeds up subsequent builds |
| `build-args` | Pass variables into the Dockerfile at build time (available as `ARG` in the Dockerfile) |

---

### Step 7 — Job Summary

```yaml
- name: Write job summary
  if: github.event_name != 'pull_request'
  run: |
    echo "## Docker Image Published :whale:" >> $GITHUB_STEP_SUMMARY
    ...
```

Appends a formatted Markdown table to the Actions run summary page. This makes it easy to find the image tag and digest after a build without digging through logs.

`$GITHUB_STEP_SUMMARY` is a special file path provided by GitHub Actions that renders as Markdown in the UI.

---

## Job: `security-scan`

```yaml
security-scan:
  needs: build-and-push
  if: github.event_name != 'pull_request'
```

- `needs: build-and-push` — This job only starts after `build-and-push` succeeds.
- Uses [Trivy](https://github.com/aquasecurity/trivy) to scan the pushed image for known CVEs (Common Vulnerabilities and Exposures).
- `exit-code: "0"` — Currently set to report findings but NOT fail the build. Change to `"1"` when you are ready to enforce security gates.

---

## Putting it all together — execution order

```
Trigger (push to main)
  │
  └─► Job: build-and-push  (runs on ubuntu-latest)
        ├── checkout
        ├── setup-qemu
        ├── setup-buildx
        ├── extract-metadata  ──► produces tags + labels
        ├── login             ──► authenticates with MGC registry
        ├── build-push        ──► builds image, pushes with tags
        └── write-summary     ──► prints result to Actions UI
              │
              └─► Job: security-scan  (runs after build-and-push)
                    └── trivy-scan    ──► reports vulnerabilities
```

---

## Common customisations

### Change the region

In the `env` block:
```yaml
env:
  REGISTRY: container-registry.br-ne1.magalu.cloud  # Northeast 1
```

### Only build for x86 (skip ARM)

In the build step:
```yaml
platforms: linux/amd64
```

Remove the `setup-qemu` step too — it is not needed without multi-platform builds.

### Fail the pipeline on HIGH/CRITICAL CVEs

In the security scan step:
```yaml
exit-code: "1"   # Changed from "0"
```

### Deploy after push

Add a third job:
```yaml
deploy:
  needs: build-and-push
  if: github.event_name != 'pull_request'
  runs-on: ubuntu-latest
  steps:
    - name: Deploy to Kubernetes
      run: |
        # kubectl set image deployment/my-app \
        #   my-app=${{ env.REGISTRY }}/${{ vars.MGC_REGISTRY_NAME }}/${{ env.IMAGE_NAME }}:${{ needs.build-and-push.outputs.image_tag }}
        echo "Deploy step — customise for your platform"
```
