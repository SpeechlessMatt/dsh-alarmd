# Releasing dsh-alarmd

Tags of the form `vX.Y.Z` trigger `.github/workflows/release.yml` on GitHub.
The workflow runs the Node checks, packages `dsh-alarmd-<version>.tar.gz`, and
attaches it with its `.sha256` to the GitHub Release.

## Local release

```sh
VERSION=0.1.0 ./tools/release.sh
```

The package contains `package.json`, `index.js`, `cordis.patch.yml`, `locale/`,
`icon.svg`, `README.md`, `LICENSE`, `TODO.md` and `skills/`.
