# Progress

## Latest Session

**Date:** 2026-12-02T08:59Z
**Verify:** PASS
**Detail:** TASK-001 done — PR #1 merged (3e78575), CI gate + smoke 6/6

### Handoff

TASK-001 xong: stack Caddy → BookStack v26.09.3 → MariaDB 11.4 trong `deploy/`, gate `init.sh`, smoke `scripts/smoke-test.sh`, CI, hướng dẫn SSO `docs/guides/sso-google-workspace.md`.
Tiếp theo theo queue: TASK-002 (OIDC Google) — BLOCKED chờ người: Google Workspace admin tạo OAuth client Internal, subdomain + TLS, VM nội bộ. TASK-003 (backup/restore), TASK-004 (ClamAV), FEAT-003 (upload) làm được ngay trên local.
Git: push/PR dùng token repo-local tại `~/.config/arabica-knowledge/gh_token` (git credential helper cấu hình trong `.git/config`; với gh: `GH_TOKEN="$(cat ~/.config/arabica-knowledge/gh_token)" gh ...`).

---

## History

- 2026-12-02 — PASS — TASK-001 Docker Compose stack + SSO guide (PR #1)
