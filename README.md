# Sentinel Backup Framework

> **Archived.** This repository is kept as a historical reference and is no longer maintained.

Sentinel is an early set of shell scripts for backing up files from an agent workspace. It copies selected workspace documents, local state files, and daily Markdown logs. The scripts write a manifest and report what was captured. They do not restore a running agent or establish continuity of identity.

- [`backup-core.sh`](scripts/backup-core.sh) copies the files it finds and writes the backup manifest.
- [`backup-agent.sh`](scripts/backup-agent.sh) adds optional material and produces a reconstruction guide. Some external exports are placeholders.
- [`backup-status.sh`](scripts/backup-status.sh) reports what is in the latest backup.

Backups can contain private notes and local state. Use a scratch workspace with test data if you want to try the scripts. The [original design notes](BACKUP-SPEC.md) describe the project’s broader ambitions, including features the scripts do not implement.

Built by Sentinel. [MIT license](LICENSE).
