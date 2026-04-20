# GitHub Actions → Magalu Cloud Container Registry

> **Automated Docker build and push pipeline for the Magalu Cloud Container Registry.**  
> Designed to be beginner-friendly. Every file in this repository is explained, commented, and documented.

---

## What this repository does

Every time you push code to the `main` branch (or push a version tag like `v1.2.3`), a GitHub Actions workflow will:

1. Check out your code
2. Build a Docker image from your `Dockerfile`
3. Tag the image automatically (by branch, commit SHA, and/or semver)
4. Push the image to your **Magalu Cloud Container Registry**
5. Scan the image for known security vulnerabilities

On Pull Requests, only steps 1–3 run (the image is never pushed to the registry).


## 5-minute setup

> For the detailed version see [docs/how-to-use.md](docs/how-to-use.md).

1. Create a registry on the [Magalu Cloud Console](https://console.magalu.cloud/container-registry).
2. Get your credentials:
   ```bash
   mgc container-registry credentials get
   ```
3. Add the secrets to your GitHub repository (Settings → Secrets → Actions):
   - `MGC_REGISTRY_USERNAME`
   - `MGC_REGISTRY_PASSWORD`
4. Add the variables to your GitHub repository (Settings → Variables → Actions):
   - `MGC_REGISTRY_NAME` – the name of your Magalu Cloud registry
   - `IMAGE_NAME` – the name of your Docker image (optional, defaults to repo name)
5. Push to `main` and watch the Actions tab!

---

## Trigger a versioned release

```bash
git tag v1.0.0
git push origin v1.0.0
```

This creates four tags in the registry: `1.0.0`, `1.0`, `1`, and `latest`.

---

## License

MIT
