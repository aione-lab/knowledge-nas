# Progress

## Latest Session

**Date:** 2026-12-02T14:30Z
**Verify:** PASS
**Detail:** FEAT-002 nội dung khởi tạo (PR #10); FEAT-001 done; SSO + branding đã chạy trên site thật

### Handoff

Site thật (`/home/aiteam/apps/knowledge-site`, project `knowledge-site`, 127.0.0.1:13000 sau nginx) chạy SSO Google, role "Nhân viên" (id 5) là registration-role, branding Arabica (PR #9), nội dung seed FEAT-002 (PR #10): 5 danh mục, dự án Hướng dẫn / Mẫu tài liệu (4 template) / Kiến thức nền viễn thông, trang chủ = tài liệu Trang chủ.
Chạy lại seed: `scripts/seed-content.sh` với API token admin (xem `docs/guides/noi-dung-khoi-tao.md`); trên site thêm `KH_ENV_FILE=<clone>/deploy/.env KH_COMPOSE_OVERRIDE=<clone>/deploy/compose.behind-proxy.yml:~/.config/arabica-knowledge/compose.site-net.yml`.
Còn lại TASK-002: admin thứ hai đăng nhập lần đầu rồi gán role Admin (API PUT /api/users/<id> roles [1]); thử Gmail cá nhân bị chặn; xóa API token tạm `site-admin-bootstrap` (file `~/.config/arabica-knowledge/site-admin-api-token`, hết hạn sau 14 ngày); rồi `lah done TASK-002`.
Sau đó: cron backup/av-scan + BACKUP_OFFHOST cho site, TASK-005 (runbook/pilot).
---

## History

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
