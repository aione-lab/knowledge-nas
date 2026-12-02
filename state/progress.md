# Progress

## Latest Session

**Date:** 2026-12-02T12:00Z
**Verify:** PASS
**Detail:** TASK-003 done — PR #3 merged (3bfe869), CI gate + smoke + backup/restore drill 15/15

### Handoff

TASK-003 xong (PR https://github.com/aione-lab/knowledge-nas/pull/3): `scripts/backup.sh` (dump DB + /config, mã hóa gpg, off-host NAS/rsync, giữ 30 bản, flock), `scripts/restore.sh` (kiểm sha256 trước, khôi phục APP_KEY, chung khóa với backup), `scripts/backup-restore-drill.sh` (chạy trong CI, xóa sạch volume — chỉ chạy trên CI hoặc stack thử), hướng dẫn `docs/guides/backup-restore.md`. Restore: 16 s trên CI, 26 s local.
Chạy drill local không đụng stack `knowledge-hub`: dùng project riêng + env/override riêng (`COMPOSE_PROJECT_NAME=kh-drill KH_ENV_FILE=<env-copy với port 9443/9088> KH_COMPOSE_OVERRIDE=<override subnet 10.250.7.0/24, 10.250.8.0/24>`).
Việc của người: cấp nơi lưu off-host (`BACKUP_OFFHOST`), lưu passphrase vào password manager, diễn tập restore trên staging trước go-live (ghi vào bảng trong guide).
Tiếp theo theo queue: TASK-004 (ClamAV, medium) — mô tả ghi "chờ PO chấp nhận phương án phát hiện sau (spec §5)"; sau đó FEAT-001… TASK-002 vẫn BLOCKED chờ OAuth client Google + hạ tầng. TASK-005 chờ FEAT-002/FEAT-003.
Dọn dẹp còn lại: nhánh local `task/TASK-003` chưa xóa (hook chặn `git branch -D`; nội dung đã squash-merge vào main) — người dùng có thể xóa tay.
Git: push/PR dùng token repo-local tại `~/.config/arabica-knowledge/gh_token` (với gh: `GH_TOKEN="$(cat ~/.config/arabica-knowledge/gh_token)" gh ...`).

---

## History

- 2026-12-02T12:00Z — PASS — TASK-003 backup/restore + drill (PR #3)
- 2026-12-02T09:15Z — FAIL — session dừng giữa TASK-003 (usage limit), WIP commit trên task/TASK-003
- 2026-12-02T08:59Z — PASS
- 2026-12-02 — PASS — TASK-001 Docker Compose stack + SSO guide (PR #1)
