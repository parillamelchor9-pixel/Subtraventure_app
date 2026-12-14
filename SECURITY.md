# Security policy

Security fixes are maintained on `main`; older versions have no separate support commitment.

## Reporting

Use **Security → Report a vulnerability** on the repository if private reporting is enabled. Otherwise contact the maintainer through an established private channel. Do not post exploits, credentials, learner information, or private device logs in public issues. Include affected versions, reproduction steps, impact, and a minimal synthetic example. No response-time guarantee is specified.

## Sensitive information

Profiles, ages, settings, and progress use local SharedPreferences. Treat device backups and exported preference/database files as private. The app requires no API keys or backend. Keep optional tooling credentials, environment files, SDK configuration, and signing material outside Git.

If a secret is exposed, revoke or rotate it immediately, notify its owner privately, and coordinate history cleanup. Deleting a file or adding `.gitignore` does not remove committed secrets. Use GitHub secrets for future CI credentials and grant only necessary workflow permissions.
