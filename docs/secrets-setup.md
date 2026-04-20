# Configuring GitHub Secrets and Variables

> GitHub Secrets store sensitive values (passwords, tokens) safely.  
> GitHub Variables store non-sensitive configuration values (names, regions).  
> The workflow reads both at runtime — **never hard-code credentials in YAML files**.

---

## Why do we need secrets?

The workflow needs to authenticate with Magalu Cloud to push the Docker image. The credentials (username + password) must be kept private. GitHub Secrets are:

- **Encrypted at rest** — GitHub never stores them in plain text.
- **Masked in logs** — If a secret value accidentally appears in a log, GitHub replaces it with `***`.
- **Scoped** — Secrets can be set per-repository or per-environment.

---

## Step 1 — Get your Magalu Cloud credentials

Run the following command in your terminal (you must be logged in with `mgc auth login`):

```bash
mgc container-registry credentials get
```

The output looks like this:

```json
{
  "username": "your-username-here",
  "password": "your-password-here",
  "email":    "your@email.com"
}
```

> **Keep this output private.** Do not paste it into chat, commit it to git, or share it in plain text.

---

## Step 2 — Add Secrets to GitHub

### Navigate to the Secrets page

1. Open your repository on GitHub.
2. Click **Settings** (top tab bar).
3. In the left sidebar, click **Secrets and variables** → **Actions**.
4. Click the **Secrets** tab.

### Add `MGC_REGISTRY_USERNAME`

1. Click **New repository secret**.
2. **Name:** `MGC_REGISTRY_USERNAME`
3. **Secret:** Paste the `username` value from the credentials output above.
4. Click **Add secret**.

### Add `MGC_REGISTRY_PASSWORD`

1. Click **New repository secret**.
2. **Name:** `MGC_REGISTRY_PASSWORD`
3. **Secret:** Paste the `password` value from the credentials output above.
4. Click **Add secret**.

Your Secrets tab should now look like this:

```
Repository secrets
┌──────────────────────────┬────────────────────┐
│ Name                     │ Updated            │
├──────────────────────────┼────────────────────┤
│ MGC_REGISTRY_PASSWORD    │ just now           │
│ MGC_REGISTRY_USERNAME    │ just now           │
└──────────────────────────┴────────────────────┘
```

---

## Step 3 — Add Variables to GitHub

Variables hold non-sensitive configuration. They are visible in logs (unlike Secrets).

### Navigate to the Variables page

1. Still in **Settings** → **Secrets and variables** → **Actions**.
2. Click the **Variables** tab.

### Add `MGC_REGISTRY_NAME`

This is the name you gave your registry when you created it in the Magalu Cloud Console.

1. Click **New repository variable**.
2. **Name:** `MGC_REGISTRY_NAME`
3. **Value:** The name of your Magalu Cloud registry (e.g. `my-company-registry`).
4. Click **Add variable**.

### Add `IMAGE_NAME` (optional)

By default the workflow uses your GitHub repository name as the image name. Override it here if you want a different name.

1. Click **New repository variable**.
2. **Name:** `IMAGE_NAME`
3. **Value:** Your desired image name (e.g. `backend-api`).
4. Click **Add variable**.

---

## Full list of required configuration

| Name | Type | Where to find it |
|------|------|-----------------|
| `MGC_REGISTRY_USERNAME` | Secret | `mgc container-registry credentials get` → `username` |
| `MGC_REGISTRY_PASSWORD` | Secret | `mgc container-registry credentials get` → `password` |
| `MGC_REGISTRY_NAME` | Variable | Name you chose when creating the registry |
| `IMAGE_NAME` | Variable (optional) | Choose any name; defaults to GitHub repo name |

---

## How the workflow uses these values

```yaml
# In .github/workflows/build-and-push.yml

env:
  REGISTRY:      container-registry.br-se1.magalu.cloud
  REGISTRY_NAME: ${{ vars.MGC_REGISTRY_NAME }}     # Variable
  IMAGE_NAME:    ${{ vars.IMAGE_NAME || github.event.repository.name }}

# ...

- name: Log in to Magalu Cloud Container Registry
  uses: docker/login-action@v3
  with:
    registry: ${{ env.REGISTRY }}
    username: ${{ secrets.MGC_REGISTRY_USERNAME }}  # Secret
    password: ${{ secrets.MGC_REGISTRY_PASSWORD }}  # Secret
```

---

## Rotating credentials

If you believe your credentials have been compromised:

1. Go to the [Magalu Cloud Console](https://console.magalu.cloud).
2. Generate new credentials for your registry.
3. Update the GitHub Secrets (`MGC_REGISTRY_USERNAME` and `MGC_REGISTRY_PASSWORD`) with the new values.
4. The old credentials are immediately invalidated.

---

## Security best practices

- **Never** commit credentials or `.env` files to git. Add `.env` to `.gitignore`.
- Use **environment-scoped secrets** for staging vs. production registries (GitHub Settings → Environments).
- Rotate credentials periodically, even if not compromised.
- Grant only the **minimum required permissions** to service accounts.
