# Arabica Knowledge Hub

Kho tri thức nội bộ của Arabica. Phase 1: BookStack v26.09.3 + MariaDB sau Caddy (TLS), đăng nhập Google Workspace.

- Phạm vi Phase 1: `docs/specs/PHASE1.md`
- Hướng dẫn SSO: `docs/guides/sso-google-workspace.md`
- Upload file, giới hạn dung lượng, file private: `docs/guides/upload-file.md`
- Triển khai (điều kiện + hướng dẫn từng bước): `docs/trien-khai/`
- Vận hành (offboarding, khôi phục, nâng cấp, sự cố, pilot): `docs/runbook-phase1.md`
- Nội dung khởi tạo: `docs/guides/noi-dung-khoi-tao.md`
- Thiết kế đầy đủ (Phase 2+): `docs/01_PRD.md` … `docs/11_Research.md`
- Quy tắc cho agent: `AGENTS.md`

## Chạy local

```bash
scripts/init-env.sh                     # tạo deploy/.env với secret ngẫu nhiên (không commit)
docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d
RUN_SMOKE=1 bash init.sh --verify       # gate check + smoke test
```

Mở https://localhost:8443 (chứng chỉ tự ký). Tài khoản mặc định của BookStack `admin@admin.com` / `password` — đổi ngay, và xóa khi đã bật SSO.

Nếu Docker báo `all predefined address pools have been fully subnetted`, thêm một file override khai báo `ipam.config.subnet` cho hai network `edge` và `data` (không commit file đó).
