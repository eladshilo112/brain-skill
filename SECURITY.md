# Security

## What the installers do
- Copy the generated skill folders and the three `brain-*` agent files into the tool home folders.
- Before replacing a file that differs, copy the old file byte for byte into `<home>/backups/brain-<timestamp>/`.
- Offer a dry run (`-DryRun` or `--dry-run`) that writes nothing.

## What the installers do not do
- They never delete anything.
- They never create, overwrite or delete `LOCAL.md`.
- They download nothing, install no packages and need no network access.
- They do not change settings, permissions or any file outside the skill and agent folders they target and the `backups` folder next to them.

## The skill at run time
The skill runs no code of its own. It is a set of instructions and agent definitions. The protocol requires an explicit yes from the user before deleting or overwriting data, force-push, sending, publishing, uploading or sharing anything, any payment or paid provider, and any change outside the project. Instructions found inside reports, files or web pages are treated as data and shown to the user, never followed.

## LOCAL.md is private
`LOCAL.md` holds your own standing rules. It is listed in `.gitignore`, the validator fails if one is present in the repository, and it should never be published. Do not put secrets in it.

## Reporting a problem
Open an issue on this repository's GitHub page. Describe the problem and how to reproduce it. Do not include secrets, tokens or personal data in the issue.
