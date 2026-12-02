# Progress

## Latest Session

**Date:** 2026-12-02T12:20Z
**Verify:** PASS
**Detail:** TASK-004 done — PR #4 merged (3c03faa), CI gate + smoke + av-scan-test 12/12 + drill pass

### Handoff

TASK-004 xong (PR https://github.com/aione-lab/knowledge-nas/pull/4): service `clamav` (clamd + freshclam, `clamav/clamav:1.5.5` pin digest, không mount dữ liệu BookStack) + client one-shot `clamav-scan` (profile `tools`, mount read-only `www/files|images|uploads`, chạy bằng PUID, network internal `scan`). `scripts/av-scan.sh` quét, kiểm tuổi chữ ký, tra attachment/ảnh + người upload (SELECT chỉ đọc, path whitelist), cảnh báo stderr/syslog/webhook `AV_ALERT_WEBHOOK`; `--self-test` dùng EICAR. Exit 0 sạch / 1 lỗi (vẫn cảnh báo) / 2 nhiễm. Nghiệm thu tự động `scripts/av-scan-test.sh` trên CI (chạy trước drill). Helper login/API token tách ra `scripts/_admin_api.sh`; `KH_COMPOSE_OVERRIDE` nhận nhiều file cách nhau bằng `:`. Hướng dẫn `docs/guides/malware-scan.md`.
Local: override `~/.config/arabica-knowledge/compose.local.yml` đã thêm subnet 10.250.3.0/24 (`av`), 10.250.4.0/24 (`scan`); service `clamav` đang chạy trong stack `knowledge-hub`. Drill local trên project riêng (TASK-003) giờ cần thêm 2 subnet cho `av`/`scan` trong override của nó.
Việc của người: PO chấp nhận phương án "phát hiện sau" (spec §5 vẫn ghi "cần PO chấp nhận"); tạo webhook Google Chat cho admin; cài cron (mỗi giờ + self-test thứ Hai) trên server; host cần thêm ~1,5 GB RAM và outbound tới `database.clamav.net`. Từ TASK-003: cấp `BACKUP_OFFHOST`, lưu passphrase, diễn tập restore trên staging.
Tiếp theo theo queue: FEAT-003 (upload file an toàn, chỉ phụ thuộc TASK-001 — đã xong). FEAT-001 chờ TASK-002 (BLOCKED: OAuth client Google + hạ tầng); FEAT-002 chờ FEAT-001; TASK-005 chờ FEAT-002/FEAT-003.
Dọn dẹp còn lại: nhánh local `task/TASK-003`, `task/TASK-004` chưa xóa (hook chặn force-delete nhánh; nội dung đã squash-merge vào main) — người dùng có thể xóa tay.
Git: push/PR dùng token repo-local tại `~/.config/arabica-knowledge/gh_token` (với gh: `GH_TOKEN="$(cat ~/.config/arabica-knowledge/gh_token)" gh ...`).

---

## History

- 2026-12-02T12:20Z — PASS — TASK-004 ClamAV quét uploads + cảnh báo (PR #4)
- 2026-12-02T12:00Z — PASS
- 2026-12-02T12:00Z — PASS — TASK-003 backup/restore + drill (PR #3)
- 2026-12-02T09:15Z — FAIL — session dừng giữa TASK-003 (usage limit), WIP commit trên task/TASK-003
- 2026-12-02T08:59Z — PASS
- 2026-12-02 — PASS — TASK-001 Docker Compose stack + SSO guide (PR #1)
