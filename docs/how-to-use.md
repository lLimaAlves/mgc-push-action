# How to Use — Step-by-Step Guide

> **Audience:** Junior developers — no prior CI/CD experience required.  
> Each step is explained in plain language with exact commands to run.

---

## Step 1 — Create the registry on Magalu Cloud

The registry is the private "warehouse" where your Docker images will be stored.

### Option A: Using the Console (easiest for beginners)

1. Open [console.magalu.cloud/container-registry](https://console.magalu.cloud/container-registry) in your browser.
2. Click **Criar Registro** (Create Registry).
3. Enter a **unique name** for your registry (e.g. `my-company-registry`).
   - Rules: 1–45 characters, lowercase letters, numbers, `.`, `_`, `-`.
   - Must start and end with a letter or number.
4. Click **Criar** (Create).
5. **Write down the registry name** — you will need it in Step 4.

### Option B: Using the CLI

```bash
# Make sure you are logged in first
mgc auth login

# Create the registry (replace "my-registry-name" with your chosen name)
mgc container-registry registries create --name my-registry-name
```

---

## Step 2 — Retrieve your credentials

```bash
mgc container-registry credentials get
```

**Expected output:**

```json
{
  "username": "user-abc123",
  "password": "supersecretpassword",
  "email": "you@example.com"
}
```

Copy the `username` and `password` — you will use them in the next step.

> **Security tip:** Do not paste these values into any chat, email, or document. Go straight to the next step.

---

## Step 3 — Add credentials as GitHub Secrets

Full guide: [docs/secrets-setup.md](secrets-setup.md)

Quick summary:

1. In your GitHub repo → **Settings** → **Secrets and variables** → **Actions** → **Secrets** tab.
2. Add `MGC_REGISTRY_USERNAME` → value: `username` from Step 2.
3. Add `MGC_REGISTRY_PASSWORD` → value: `password` from Step 2.

---

## Step 4 — Add configuration as GitHub Variables

1. Still in **Settings** → **Secrets and variables** → **Actions** → **Variables** tab.
2. Add `MGC_REGISTRY_NAME` → value: the registry name you chose in Step 1.
3. (Optional) Add `IMAGE_NAME` → value: whatever you want your Docker image to be called.

---

## Step 5 — Add (or confirm) your Dockerfile

The workflow builds the image using the `Dockerfile` at the root of your repository.

A working example `Dockerfile` already exists in this repo. If you want to use it for a real project, replace the `app/` folder with your application code and adjust the `Dockerfile` accordingly.

**Test the Dockerfile locally first:**

```bash
# Build the image
docker build -t my-app:local .

# Run a container from it
docker run --rm -p 3000:3000 my-app:local

# Open http://localhost:3000 in your browser
```

If it works locally, it will work in CI too.

---

## Step 6 — Push to `main` and watch the workflow run

```bash
# Stage all changes
git add .

# Commit with a descriptive message
git commit -m "feat: add GitHub Actions workflow for Magalu Cloud Registry"

# Push to main
git push origin main
```

**Watch it run:**

1. Go to your GitHub repository.
2. Click the **Actions** tab.
3. You will see a workflow called **"Build and Push Docker Image to Magalu Cloud Registry"** running.
4. Click on it to see the real-time log.

If everything is set up correctly, the build will go green in 3–5 minutes and you will see your image in the Magalu Cloud Console.

---

## Step 7 — Release a versioned image (optional but recommended)

Version tags automatically produce semantic version tags in the registry:

```bash
# Tag the current commit as v1.0.0
git tag v1.0.0

# Push the tag to GitHub — this triggers the workflow again
git push origin v1.0.0
```

This will create the following tags in your registry:

| Tag | Example full image reference |
|-----|------------------------------|
| `1.0.0` | `container-registry.br-se1.magalu.cloud/my-registry/my-app:1.0.0` |
| `1.0` | `container-registry.br-se1.magalu.cloud/my-registry/my-app:1.0` |
| `1` | `container-registry.br-se1.magalu.cloud/my-registry/my-app:1` |
| `latest` | `container-registry.br-se1.magalu.cloud/my-registry/my-app:latest` |
| `sha-abc1234` | `container-registry.br-se1.magalu.cloud/my-registry/my-app:sha-abc1234` |

---

## Step 8 — Pull the image from the registry (verify it worked)

On any machine with Docker and the `mgc` CLI:

```bash
# Get credentials
mgc container-registry credentials get

# Log in to the registry
docker login https://container-registry.br-se1.magalu.cloud

# Pull the image (replace values with yours)
docker pull container-registry.br-se1.magalu.cloud/my-registry/my-app:latest

# Run it
docker run --rm -p 3000:3000 \
  container-registry.br-se1.magalu.cloud/my-registry/my-app:latest
```

---

## Troubleshooting

### Workflow fails at "Log in to Magalu Cloud Container Registry"

- Double-check `MGC_REGISTRY_USERNAME` and `MGC_REGISTRY_PASSWORD` in GitHub Secrets.
- Make sure there are no leading/trailing spaces in the values.
- Try re-running `mgc container-registry credentials get` and updating the Secrets.

### Workflow fails at "Build and push Docker image"

- Check that your `Dockerfile` builds successfully locally: `docker build .`
- Look at the error message in the logs — it usually says exactly what is wrong.

### Image appears in registry but wrong tag

- Check the `IMAGE_NAME` variable in GitHub Variables.
- Make sure `MGC_REGISTRY_NAME` matches the registry name in the Magalu Cloud Console exactly (case-sensitive).

### "unauthorized" error when pulling locally

- Your local Docker session may have expired. Run `docker login https://container-registry.br-se1.magalu.cloud` again.
- Make sure the registry is in the same region you are trying to pull from.

---

## What happens on a Pull Request?

When you open a PR targeting `main`, the workflow **builds** the image but does **not push** it. This is intentional:

- You get feedback on whether the build even compiles, without polluting the registry with unreviewed code.
- Merge the PR → code lands in `main` → the push workflow runs automatically.

---

## Customising the workflow

| What you want to change | Where to change it |
|-------------------------|--------------------|
| Target branch | `on.push.branches` in the YAML |
| Registry region | `env.REGISTRY` in the YAML |
| Build platforms (arm64, etc.) | `platforms` in the build step |
| Fail on vulnerabilities | `exit-code` in the Trivy step |
| Add more build-time arguments | `build-args` in the build step |

See [docs/workflow-explained.md](workflow-explained.md) for a full walkthrough of every field.
