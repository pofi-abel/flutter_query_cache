# Auto Version Increment Workflow

This GitHub workflow automatically increments the package version every time code is pushed to the `main` branch.

## How it works

1. **Trigger**: The workflow runs on every push to the `main` branch, except when:
   - Only documentation files (README.md, LICENSE) are changed
   - Only workflow files in `.github/` are changed
   - The commit message contains `[skip-version-increment]` or `chore: bump version`

2. **Version increment**: The workflow:
   - Reads the current version from `pubspec.yaml`
   - Validates it follows semantic versioning (X.Y.Z format)
   - Increments the patch version (Z) by 1
   - Updates `pubspec.yaml` with the new version
   - Adds an entry to `CHANGELOG.md` with the new version

3. **Commit**: The changes are committed back to the main branch with a commit message that includes `[skip-version-increment]` to prevent infinite loops.

## Customization

- To skip version increment for a specific push, include `[skip-version-increment]` in your commit message
- To increment minor or major versions instead, you would need to modify the workflow or use manual version management
- The workflow currently increments only the patch version (0.1.0 → 0.1.1 → 0.1.2, etc.)

## Files modified by this workflow

- `pubspec.yaml` - version field is updated
- `CHANGELOG.md` - new version entry is prepended

## Security

The workflow uses the default `GITHUB_TOKEN` which has write permissions to the repository. No additional secrets are required.