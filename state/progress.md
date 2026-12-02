# Progress

## Latest Session

**Date:** 2026-12-02T13:36Z
**Verify:** STOPPED
**Detail:** TASK-002 phần 1 (PR #7) — site chạy sau nginx, chờ OAuth client Google

### Handoff

TASK-002 đang làm (phần 1 xong, PR #7): overlay `deploy/compose.behind-proxy.yml` chạy sau nginx host.
Bản thật đã chạy (ngoài repo): bản clone `/home/aiteam/apps/knowledge-site` (branch main), project `knowledge-site`, `APP_URL` = domain thật, `127.0.0.1:13000` ← nginx host. Subnet override `~/.config/arabica-knowledge/compose.site-net.yml`. Lệnh: `docker compose -f deploy/docker-compose.yml -f deploy/compose.behind-proxy.yml -f ~/.config/arabica-knowledge/compose.site-net.yml --env-file deploy/.env ...` chạy trong thư mục clone. Container web cũ chiếm 13000 (`asf-web-1`) đã dừng theo yêu cầu người dùng, restart=no.
Admin mặc định đã đổi thành break-glass (thông tin trong `~/.config/arabica-knowledge/site-breakglass-admin.txt`, 600). Đã đặt Settings > Registration: email domain restriction = domain công ty, registration-enabled=false.
Còn lại của TASK-002: người dùng tạo OAuth client Google (Internal) với redirect `https://<domain>/oidc/callback`, điền vào `~/.config/arabica-knowledge/google_oauth.env`; sau đó bật `AUTH_METHOD=oidc` trên bản site, lấy `sub` 2 admin bằng `OIDC_DUMP_USER_DETAILS`, `bookstack:create-admin --external-auth-id`, kiểm nghiệm thu. Email admin: hỏi người dùng (không ghi vào repo public).
Chưa làm cho bản site: cron backup/av-scan, BACKUP_OFFHOST.
---

## History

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
