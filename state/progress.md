# Progress

## Latest Session

**Date:** 2026-12-03T03:50Z
**Verify:** PASS
**Detail:** TASK-009 hướng dẫn triển khai .docx (PR #15); TASK-005 còn pilot

### Handoff

Site thật chạy đủ: SSO Google, role Nhân viên, branding, nội dung seed, cron backup 02:15 + av-scan mỗi giờ + self-test thứ Hai (crontab user aiteam, log ở ~/.local/state/knowledge-site/log/, backup ở ~/backups/knowledge-site, passphrase ~/.config/arabica-knowledge/site-backup-passphrase).
TASK-005 để in-progress: runbook `docs/runbook-phase1.md` xong (PR #12), site đã deploy; còn **pilot** (mục 9 runbook) là việc của người — đóng TASK-005 khi pilot xong.
Chờ người (không chặn agent): BACKUP_OFFHOST (đích ngoài host), AV_ALERT_WEBHOOK (Google Chat), cất passphrase backup ngoài server, admin thứ hai đăng nhập rồi gán Admin, thử Gmail cá nhân bị chặn, xóa API token tạm `site-admin-bootstrap` khi không cần nữa.
Bộ tài liệu triển khai: `docs/trien-khai/` (điều kiện + hướng dẫn 11 bước), PR #13.
Đề xuất tiếp (chờ người quyết đích backup + webhook): backup DB mỗi giờ (RPO 1h), cảnh báo backup lỗi/ổ đầy/site sập, phân quyền theo phòng ban trước khi đưa tài liệu nhạy cảm.
Gói phát hành: tag `v1.0.0`, file `~/releases/knowledge-hub/knowledge-hub-v1.0.0.tar` (+ .sha256), tạo bằng `scripts/package-release.sh v1.0.0`; cài theo `docs/trien-khai/03-goi-phat-hanh.md`.
Queue không còn item agent tự làm được.
---

## History

- 2026-12-03T09:50Z — PASS — TASK-009 hướng dẫn triển khai dạng Word v1.0.0 (PR #15)
- 2026-12-03T08:45Z — PASS — TASK-008 gói phát hành offline, tag v1.0.0 (PR #14)
- 2026-12-03T08:10Z — PASS — TASK-007 tài liệu điều kiện + hướng dẫn triển khai (PR #13)
- 2026-12-03T03:50Z — PASS — TASK-002 đóng; TASK-006 cron site (PR #11); TASK-005 runbook (PR #12), chờ pilot

- 2026-12-02T14:30Z — PASS — FEAT-002 nội dung khởi tạo + kiến thức viễn thông (PR #10)

- 2026-12-02T12:32:15.127Z — PASS
- 2026-12-02T12:35Z — PASS
- 2026-12-02T12:35Z — PASS — FEAT-003 upload file an toàn (PR #6)
- 2026-12-02T12:20Z — PASS
- 2026-12-02T12:20Z — PASS — TASK-004 ClamAV quét uploads + cảnh báo (PR #4)
- 2026-12-02T12:00Z — PASS
- 2026-12-02T12:00Z — PASS — TASK-003 backup/restore + drill (PR #3)
- 2026-12-02T09:15Z — FAIL — session dừng giữa TASK-003 (usage limit), WIP commit trên task/TASK-003
- 2026-12-02T08:59Z — PASS
- 2026-12-02 — PASS — TASK-001 Docker Compose stack + SSO guide (PR #1)
