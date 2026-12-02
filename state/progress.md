# Progress

## Latest Session

**Date:** 2026-12-02T12:35Z
**Verify:** PASS
**Detail:** FEAT-003 done — PR #6 merged (ca1dd59), CI gate + smoke + upload-test 12/12 + av-scan-test + drill pass

### Handoff

FEAT-003 xong (PR https://github.com/aione-lab/knowledge-nas/pull/6): Caddy `request_body max_size {$PROXY_MAX_BODY:55MB}` (biến mới trong compose + `.env.example`) trả 413 trước khi tới PHP; BookStack vẫn trả 422 cho file > `FILE_UPLOAD_SIZE_LIMIT` (50 → 51.200.000 byte vì BookStack đếm KiB); PHP trong image 100M, không sửa. `STORAGE_TYPE=local_secure_restricted` đã có từ TASK-001. Nghiệm thu tự động `scripts/upload-test.sh` (CI, sau smoke): upload/tải đúng byte khi đăng nhập, sát/vượt giới hạn, 413 ở proxy, ảnh gallery, ẩn danh bị chặn (attachment/ảnh → /login, API 401), đường dẫn trên đĩa không bị phục vụ, `www/uploads` public trống. Hướng dẫn `docs/guides/upload-file.md` (có bước kiểm tay trên staging sau khi bật SSO).
Local: proxy trong stack `knowledge-hub` đã tạo lại với Caddyfile mới; mỗi lần chạy upload-test để lại 1 book trong recycle bin + 1 API token `upload-test` (giống av-scan-test).
Queue còn lại đều chờ việc của người: TASK-002 (OIDC Google) chờ OAuth client Internal + subdomain/TLS + VM — mọi dependency kỹ thuật (TASK-001/003/004, FEAT-003) đã xong, có thể bỏ khỏi `depends_on` khi có đầu vào; FEAT-001 chờ TASK-002; FEAT-002 chờ FEAT-001; TASK-005 chờ FEAT-002.
Việc của người (tồn từ trước): PO chấp nhận phương án quét malware "phát hiện sau"; webhook Google Chat; cron av-scan + backup trên server; `BACKUP_OFFHOST`, passphrase, diễn tập restore staging; OAuth client Google + hạ tầng cho TASK-002.
Dọn dẹp: nhánh local `task/TASK-003`, `task/TASK-004`, `feat/FEAT-003` đã squash-merge nhưng chưa xóa (hook chặn xóa nhánh) — người dùng xóa tay.
Git: push/PR dùng token repo-local tại `~/.config/arabica-knowledge/gh_token` (với gh: `GH_TOKEN="$(cat ~/.config/arabica-knowledge/gh_token)" gh ...`).

---

## History

- 2026-12-02T12:35Z — PASS — FEAT-003 upload file an toàn (PR #6)
- 2026-12-02T12:20Z — PASS
- 2026-12-02T12:20Z — PASS — TASK-004 ClamAV quét uploads + cảnh báo (PR #4)
- 2026-12-02T12:00Z — PASS
- 2026-12-02T12:00Z — PASS — TASK-003 backup/restore + drill (PR #3)
- 2026-12-02T09:15Z — FAIL — session dừng giữa TASK-003 (usage limit), WIP commit trên task/TASK-003
- 2026-12-02T08:59Z — PASS
- 2026-12-02 — PASS — TASK-001 Docker Compose stack + SSO guide (PR #1)
