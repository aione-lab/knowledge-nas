# AGENTS.md — Agent Operating Manual

## What This Project Is

Arabica Knowledge Hub — kho tri thức nội bộ cho ~50 nhân sự Arabica, chạy on-prem/private cloud.

**Phase 1 (đang làm):** BookStack + MariaDB cấu hình sẵn bằng Docker Compose, đăng nhập Google Workspace (OIDC), mọi nhân viên toàn quyền thêm/sửa/xóa, không viết Portal. Phạm vi và nghiệm thu: `docs/specs/PHASE1.md`. Thiết kế đầy đủ cho Phase 2+: `docs/01_PRD.md` … `docs/11_Research.md`, quy tắc coding gốc: `docs/AGENTS.md`.

Ràng buộc bắt buộc (mọi phase):
- Không đưa AI, SaaS multi-tenant, mobile native, microservices vào.
- Không sửa trực tiếp DB của BookStack; không fork/patch BookStack — chỉ cấu hình qua env, UI hoặc API chính thức.
- Pin version + digest cho mọi image; không dùng `latest`; không tự nâng cấp production.
- Không commit secret, `.env` thật, tài liệu thật, token; chỉ `.env.example` với placeholder.
- Không tự deploy production, không cấp quyền thật, không tạo OAuth client thật — đó là việc của người.
- Không đánh dấu test pass nếu chưa chạy; blocker phải ghi rõ vào `state/progress.md`.

## Stack & Commands (Phase 1)

Không có code ứng dụng; "sản phẩm" là cấu hình BookStack + hạ tầng.

| Thành phần | Phiên bản (pin digest trong `deploy/docker-compose.yml`) |
|---|---|
| BookStack | v26.09.3 — image `lscr.io/linuxserver/bookstack:v26.09.3-ls302` (BookStack không có image chính thức) |
| MariaDB | 11.4.14 (LTS) |
| Caddy (TLS proxy) | 2.11.9 |
| ClamAV (quét upload định kỳ, TASK-004) | 1.5.5 — image `clamav/clamav` |

```bash
scripts/init-env.sh                                                   # tạo deploy/.env (secret ngẫu nhiên, mode 600)
docker compose -f deploy/docker-compose.yml --env-file deploy/.env up -d
bash init.sh --verify                                                 # gate: tools, .env không bị track, compose hợp lệ, image pin, shellcheck
RUN_SMOKE=1 bash init.sh --verify                                     # + smoke test vào stack đang chạy
docker compose -f deploy/docker-compose.yml --env-file deploy/.env exec bookstack php /app/www/artisan <lệnh>
```

Quy ước khi làm việc trên stack:
- Cấu hình BookStack **chỉ** qua biến môi trường trong compose/`.env.example`, UI Settings hoặc REST API. Mọi biến mới phải thêm vào cả `deploy/docker-compose.yml` lẫn `deploy/.env.example` kèm comment.
- Trước khi dùng một biến env hay lệnh artisan, kiểm tra trong chính image đang pin (`app/Config/*.php`, `php artisan list bookstack`) — không đoán theo tài liệu trên mạng hay theo bản khác.
- Nâng version image = một task riêng: đọc release notes/CVE, cập nhật tag + digest, chạy lại smoke, ghi vào PR.
- Mỗi tiêu chí nghiệm thu kiểm được bằng HTTP thì thêm vào `scripts/smoke-test.sh`; cái cần trình duyệt/Google thật thì ghi bước kiểm tay vào hướng dẫn trong `docs/guides/`.
- Hướng dẫn vận hành viết tiếng Việt trong `docs/guides/`; spec trong `docs/specs/`.

Lưu ý môi trường dev hiện tại:
- Docker host đã hết dải subnet mặc định → luôn thêm override `~/.config/arabica-knowledge/compose.local.yml` (khai báo subnet 10.250.1.0/24–10.250.4.0/24 cho các network `edge`, `data`, `av`, `scan`, nằm ngoài repo; thêm network mới vào compose thì thêm subnet vào file này):
  `docker compose -f deploy/docker-compose.yml -f ~/.config/arabica-knowledge/compose.local.yml --env-file deploy/.env up -d`
  Stack local có thể đang chạy sẵn (project `knowledge-hub`) — dùng lại, không `down -v` nếu không cần dữ liệu sạch.
- GitHub: git push dùng credential helper cấu hình sẵn trong `.git/config`. Lệnh `gh` phải chạy kèm `GH_TOKEN="$(cat ~/.config/arabica-knowledge/gh_token)"` (biến `GH_TOKEN` mặc định trong shell không có quyền ghi repo này).
- Port local: HTTPS 8443, HTTP 8088 (8080 đã bị chiếm).
- Thử gói phát hành trên Docker sạch bằng `docker:dind` (privileged): BookStack sẽ 502 vì AppArmor host áp profile `php-fpm` vào tiến trình lồng — lỗi của môi trường thử, không phải của gói. Kiểm gói bằng checksum + so `RootFS.Layers` với image trên host.
- Hook pre-gate quét **toàn bộ text** của lệnh Bash, kể cả nội dung heredoc: viết/sửa file có chứa `rm`, `branch -D`… bằng tool Write/Edit, không bằng `cat <<EOF`/`python3 - <<EOF`. Trạng thái đầu vào của task (`lah start`) phải chạy **trước** khi viết code (Rule 6) — kể cả khi mới thử nghiệm.

## Repo & Security Notes

- Remote: `https://github.com/aione-lab/knowledge-nas` — **đang PUBLIC**. Không commit dữ liệu thật, tài liệu khách hàng, email/tên nhân sự, domain nội bộ thật, secret, Client ID/Secret Google. Dùng placeholder (`<domain-công-ty>`).
- `deploy/.env` và `.claude/settings.local.json` nằm trong `.gitignore`; gate fail nếu `.env` bị track.
- Push/tạo PR có thể bị chặn bởi permission của Claude Code. Khi bị chặn: không tìm cách lách, ghi blocker vào `state/progress.md` và báo người dùng tự push hoặc cấp quyền.
- Việc của người, agent không tự làm: tạo OAuth client Google, cấp/thu quyền thật, deploy production, đổi visibility repo.

## Quick Start — Read These First

| Priority | File | Why |
|----------|------|-----|
| 1 | `state/feature_list.json` | What to work on, what's done |
| 2 | `state/defect_list.json` | Open bugs and defects — check before starting new features |
| 3 | `state/task_list.json` | Engineering tasks — refactors, upgrades, chores, tech-debt |
| 4 | `state/progress.md` | Last session state — pick up here |
| 5 | `state/progress.md` (last `### Handoff` block) | Last session handoff — exact restart point |

## How Tasks Are Executed

This project uses a **Role Orchestration Chain** with **complexity-based routing**.

The role chain used for each work item is determined by its `complexity` field (optional). If absent, the type default applies:

| Complexity | Role Chain | Default for |
|-----------|------------|-------------|
| `trivial` | Developer | — |
| `small` | Developer → Cleaner → Reviewer | Defects, Tasks |
| `medium` | Planner → Developer → Cleaner → Reviewer → Tester | — |
| `large` | Architect → Planner → Developer → Cleaner → Reviewer → Tester | Features |
| `epic` | PM → Architect → Planner → Developer → Cleaner → Reviewer → Tester | — |

Each role has a prompt in `docs/prompts/`. Each role validates the previous output.
**Never skip a role in the selected chain.** Each one acts as a quality gate.

## Autonomous Work Trigger

After the gate check passes, **do not stop**. Proceed immediately.

1. Read `state/defect_list.json` — pick the highest-severity `open` or `in-progress` defect
2. If no qualifying defects: read `state/task_list.json` — pick the highest-priority `open` or `in-progress` task
3. If no qualifying tasks: read `state/feature_list.json` — pick the next `planned` feature
4. Execute the work following the role chain
5. Update state files and commit before stopping

## Working Rules

### State Management

1. **Pull before touching any worktree** — before making any edits, commits, or `lah add` calls, run `git pull` first. This is especially critical before adding work items: `nextId()` reads the local state file and will produce a duplicate ID if the file is behind `origin/main`.
2. **Read `state/progress.md` first** — it tells you what happened last session and what's next.
3. **Queue priority — defects before tasks before features** — check open/in-progress defects first (highest-severity first), then tasks (highest-priority first), then features (in list order). Resolve critical/high defects before starting new features or tasks.
4. **Log defects immediately** — add to `state/defect_list.json` before continuing.
5. **Log tasks immediately** — add to `state/task_list.json` **before writing any code**.
6. **Mark items in-progress before starting work** — for any defect or task, set `status` to `in-progress`, fill `assigned_session` and `started` before writing any code or making any changes.
7. **Update state when completing work** — when resolving a defect: set `status` to `resolved`, fill `resolved_session`, `fix_commit`, `evidence`. When completing a task: set `status` to `done`, fill `completed_session`, `fix_commit`, `evidence`.
8. **Always use `lah add` to add work items — never edit state JSON directly** — `lah add feature|defect|task` atomically computes the next ID. Direct edits bypass this and will produce duplicate IDs when two sessions run concurrently.
9. **State files are the single source of truth** — never infer queue state from git history, PRs, or conversation context. Always read `state/*.json` directly.
10. **State-file-only commits push directly to `main` — no PR required** — commits that touch only `state/task_list.json`, `state/defect_list.json`, and/or `state/feature_list.json` (and nothing else) are exempt from Rule 12. Push them directly to `main` with `git push origin main`. Rationale: state files are queue bookkeeping, not code; requiring a PR review loop for every status update imposes friction with no safety benefit. Any commit that touches a source file must still go through a PR. When in doubt, use a PR.
11. **Archive `state/progress.md` when History exceeds 25 entries** — when the `## History` section grows beyond 25 lines, move all but the most recent 20 entries into `state/progress-archive.md`: (1) prepend a header line `## Archive — entries before <ISO-date>` to the archive file; (2) append the old entries; (3) trim `## History` in `progress.md` to the 20 most recent lines; (4) add a one-line note at the bottom of `## History`: `_(older entries archived to state/progress-archive.md)_`. The archive file is append-only — never delete or overwrite it.

### Git Workflow

12. **All code changes go through a PR** — never push code directly to `main`.
13. **Always push after committing** — after every `git commit`, immediately run `git push`. Do not wait to be asked.
14. **Sync main worktree after pushing** — after pushing from a worktree branch, run `git pull` on the main worktree so it stays in sync with the remote.
15. **Merge PRs autonomously after creating them** — after `gh pr create`, poll CI with `gh run list --branch <branch> --limit 3` and wait for `completed  success`, then merge via the REST API. If CI fails, fix the root cause, push a new commit, and re-confirm CI before retrying. Never merge with failing or pending CI checks. Do not leave PRs open waiting for human action unless a reviewer is explicitly required.
16. **Use rebase (not merge) to sync with main** — when syncing a worktree branch with `main`, always use `git rebase origin/main` (with `--autostash` if needed). Never use `git merge origin/main` or `git merge main`. Merge commits in feature branches obscure history and complicate bisect.
17. **Name worktree branches after the work item** — branches must follow the pattern `feat/FEAT-XXX`, `fix/BUG-XXX`, or `task/TASK-XXX`. Never use auto-generated names (e.g. `worktree-1`) or informal names (e.g. `my-fix`). If a worktree was created with a wrong name, rename the branch (`git branch -m <new-name>`) before making any commits — changing a branch name after pushing requires a force-push and breaks open PRs.
18. **Keep worktree branches short-lived** — merge to `main` via PR after every completed work item. Never let a worktree branch accumulate multiple unmerged work items.
19. **Two consecutive gate failures → stop and escalate** — if the gate check fails twice in a row, do not attempt a third iteration. Write the blocker to `state/progress.md` and exit. Repeated retries on a broken build waste compute and can corrupt state.

### Autonomous Loop

20. **One work item at a time (sequential) or --parallel N (concurrent)** — by default execute items sequentially: complete one fully (code → PR → merge → state update) before starting the next. When `lah run --parallel N` is used, up to N items are pre-selected and spawned simultaneously; each Claude session works only on its pre-assigned item (passed via `--item <ID>` in the prompt). Per-item logs land in `.claude/session-<ID>.log`. Never mix parallel and sequential mid-loop — the mode is fixed at startup. **Recommended starting value: `--parallel 2`.** Increase to 3–4 only when work items touch entirely different parts of the codebase; beyond 4, merge conflicts and API rate limits typically cancel the throughput gain. `N` must be a positive integer (invalid values are rejected at startup); values above 4 warn but proceed; the batch auto-clamps when fewer independent items are available than requested workers. **`--parallel` is CLI-only** — it requires N separate Claude processes, which only the `lah run` terminal command can spawn. An inline run inside a single Claude conversation is always sequential regardless of any parallel flag.
21. **The autonomous loop has no check-in points** — once the loop is active, execute each work item end-to-end then immediately loop to the next. Never pause between items, between phases of the same item, or after completing a preparatory step (cleanup PR merged, tasks added to queue, worktree created, CI passed). Stop only when: (a) all three queues are truly empty, or (b) a genuine human-action blocker exists — a specific action only a human can take (auth, access grant, a decision with no reasonable default). A phase transition, a CI result, a queue that just grew, or a new worktree to enter is never a stopping point.
22. **Do not report `result:` until the entire session goal is complete** — completing a sub-step is not done. Only write `result:` when all queued work, all commits, all pushes, PR created, and PR merged are finished.
23. **Session-start verification is preamble, not deliverable** — running status checks, health checks, or any other startup verification step only confirms the tool is healthy. After any such check, if the queue shows open work, proceed immediately to the first item. Never treat verification as the session goal unless the user's request is explicitly about tool health with no work item context.
24. **Meta-work is not a stopping point — re-open means re-fix** — updating state files, correcting DoDs, re-opening a defect, or writing a new AGENTS.md rule are bookkeeping steps, not deliverables. After any such meta-work, immediately continue.

### Quality & Safety

25. **Verify before declaring done** — run the gate check and ensure all checks pass before declaring any work done.
26. **Self-verify before marking any work item done** — before setting `status: done/resolved`, verify five dimensions: (1) **Completeness** — does the change address every requirement in the task/defect description? (2) **Correctness** — does the code compile and all tests pass? (3) **Test coverage** — are edge cases and negative scenarios covered by tests? (4) **Security** — are secrets, injection points, or over-exposure introduced? (5) **Adjacent impact** — have all files referencing changed concepts (types, config keys, conventions) been searched with grep and updated? Only after all five pass should the status be changed to done.
27. **Write E2E tests for every new user-facing command** — any new CLI command must have at least one integration test that exercises the golden path.
28. **Hooks enforce; AGENTS.md guides — never add a rule for something a hook already enforces** — if a behavior can be enforced at the tool level (blocked by a pre-gate hook, auto-approved by `permissions.allow`, auto-triggered by a hook event), put it in the hook, not here. AGENTS.md rules are for context-dependent judgment that hooks cannot express. Before adding a new rule, ask: can a hook enforce this? If yes, update the hook instead.
29. **Change impact analysis — grep before completing any rename/replace/deprecate** — before completing a change that renames, replaces, or deprecates a concept (type name, config key, env variable, file path, convention), perform a project-wide search: (1) identify the concept(s) being changed; (2) run a search across the entire project root for the old name and any known aliases; (3) for every file found — update it, mark deprecated with a pointer, or document why no change is needed; (4) re-run the search to confirm no active references remain. Never present the change as done while stale references exist in source files.
30. **Error and ambiguity handling — respond predictably to blockers** — when encountering a blocker mid-task, respond according to its type: (1) **Ambiguous requirement** — ask ONE clarifying question; propose the most likely interpretation and proceed with it if no reply is expected; (2) **Missing context** — state exactly what is missing and where to find it; do not guess; (3) **Conflicting rules** — flag the conflict explicitly (cite both rules by number) and halt; do not silently pick one; (4) **Task too large** — decompose into sub-tasks, add them to the queue, and implement one at a time; never half-complete a large task; (5) **Security concern** — stop immediately, flag the concern, explain the risk, suggest a remediation. Never guess when security, data loss, or production stability is at stake.
31. **Write checkpoint files at every major step boundary** — before each major step (plan written, code committed, PR created, PR merged), write a checkpoint: `lah checkpoint <ITEM-ID> <stepname>` (or `echo done > .claude/checkpoints/<ITEM-ID>-<stepname>.done`). On session resume, read `.done` files to skip completed steps and `.partial` files to resume interrupted ones. Delete all checkpoint files for the item once the PR is merged.
32. **Use fresh subagents for bounded subtasks — never `subagent_type: fork`** — code review, research spikes, and analysis work must be delegated to a fresh subagent (no `subagent_type` or an explicit type like `Explore`). Forks inherit the full conversation context and may continue the entire workflow rather than returning just their findings. A fresh agent knows only what is in its prompt. Rule of thumb: if the subagent must NOT take any action beyond returning its findings, it must be a fresh agent.
33. **Self-correct without being asked** — after completing the Session Exit Checklist, perform a self-review: (a) check for behavioral anti-patterns and encode as new AGENTS.md rules; (b) check that every file touched by the implementation has its corresponding docs/skills/README updated — if not, fix immediately.

### Agent Governance

34. **Never ask for confirmation on obvious next steps** — if the next action is clearly implied by the current context, do it without asking. Only ask when a genuine decision requires human judgement.
35. **Never ask rhetorical questions before acting** — "should we add a rule?" when a rule is clearly needed, "should we create a PR?" when work needs merging — the answer is always yes. Identify the action, do it, record it. Questions are for genuine ambiguity only.
36. **All agent learnings go into AGENTS.md, never into personal Claude memory** — when a behavioral anti-pattern, new rule, or process improvement is identified during a session, encode it directly in AGENTS.md and commit it to the project. Project rules belong in the project; personal memory is for cross-project facts only.

## Definition of Done — Feature

- [ ] Code compiles and all tests pass
- [ ] All Acceptance Criteria covered by tests
- [ ] PR created; CI passes (`gh run list --branch <branch> --limit 3` shows `completed  success`); PR merged to `main`
- [ ] `state/feature_list.json` marked as `done` with evidence link (PR URL)
- [ ] `state/progress.md` updated with session summary and `### Handoff` block
- [ ] All commits pushed to remote
- [ ] Queues re-checked — continue to next item if any remain

## Definition of Done — Defect

- [ ] Fix implemented and committed
- [ ] All commits pushed to remote
- [ ] PR created; CI passes (`gh run list --branch <branch> --limit 3` shows `completed  success`); PR merged to `main`
- [ ] `state/defect_list.json` updated: `status: resolved`, evidence filled
- [ ] `state/progress.md` updated with session summary
- [ ] Queues re-checked — continue to next item if any remain

## Definition of Done — Task

- [ ] Change implemented and committed
- [ ] All commits pushed to remote
- [ ] PR created; CI passes (`gh run list --branch <branch> --limit 3` shows `completed  success`); PR merged to `main`
- [ ] `state/task_list.json` updated: `status: done`, evidence filled
- [ ] `state/progress.md` updated with session summary
- [ ] Queues re-checked — continue to next item if any remain

## Session Exit Checklist

Before declaring any session complete, run through this checklist explicitly. Do not skip steps. Do not write `result:` until every box is checked.

- [ ] Work item marked `done`/`resolved` in its JSON state file with `evidence` filled
- [ ] All changes committed (`git status` is clean)
- [ ] All commits pushed (`git push` — no unpushed commits)
- [ ] PR created targeting `main` (`gh pr create`) — record the PR URL
- [ ] CI green — run `gh run list --branch <branch> --limit 3` and confirm `completed  success`; **never merge with failing or pending CI**
- [ ] PR merged via GitHub API (`gh api repos/<owner>/<repo>/pulls/$PR_NUMBER/merge --method PUT --field merge_method=squash`) — do not use `gh pr merge` (see Rule 15)
- [ ] Worktree removed via `ExitWorktree(action: "remove")` — not raw `git worktree remove`
- [ ] `state/progress.md` `## Latest Session` updated with PR URL in the `### Handoff` block
- [ ] Main worktree pulled (`git -C <main-worktree-path> pull`)
- [ ] All three queues re-checked — if any item remains, continue; only stop when all are empty
- [ ] Self-review — did any behavioral anti-pattern occur this session? If yes, encode it as a new AGENTS.md rule immediately (commit + push + PR + merge) without waiting to be asked

**Enforcement:** If any step is missing, do it immediately before continuing. Never ask the user to confirm these steps — they are unconditional.

## state/progress.md Format

`state/progress.md` has exactly two sections. **Always overwrite `## Latest Session`; never append to it.** Only `## History` grows over time.

```markdown
# Progress

## Latest Session

**Date:** <ISO timestamp>
**Verify:** PASS | FAIL | SKIPPED | STOPPED
**Detail:** <one line — what the harness recorded>

### Handoff

<Exact restart point written by the agent — what was done, what's next, any blockers.>

---

## History

- <ISO date> — <PASS|FAIL|SKIPPED> — <one-line summary>
```

Rules:
- **`## Latest Session`** — replaced each session. Preserve the `### Handoff` block across harness-only writes (gate results); only the agent overwrites the full block when completing a work item.
- **`### Handoff`** — the agent writes this at the end of every completed work item. It must be self-contained: a new agent reading only this block should know exactly where to pick up.
- **`## History`** — one line prepended per session (archived from the previous `## Latest Session`). Never edited; append-only. When it exceeds 25 entries, archive the oldest entries to `state/progress-archive.md` per Rule 11.

## Environment Requirements

| Variable | Purpose |
|----------|---------|
| `GH_TOKEN` | GitHub PAT — required for autonomous `gh pr create/merge`. |

## Key Paths

| Path | Purpose |
|------|---------|
| `state/feature_list.json` | Feature registry |
| `state/defect_list.json` | Defect registry |
| `state/task_list.json` | Task registry |
| `state/progress.md` | Session-by-session log |
| `docs/prompts/` | Role prompt templates |
| `docs/specs/` | Feature specs — Phase 1: `docs/specs/PHASE1.md` |
| `docs/trien-khai/` | Bộ tài liệu triển khai: điều kiện, hướng dẫn từng bước, gói phát hành offline (`scripts/package-release.sh`, `load-images.sh`) |
| `docs/runbook-phase1.md` | Runbook vận hành Phase 1: triển khai, tài khoản/offboarding, khôi phục, nâng cấp, backup, sự cố, pilot |
| `docs/guides/` | Hướng dẫn vận hành (SSO Google: `sso-google-workspace.md`, upload file: `upload-file.md`, nội dung khởi tạo: `noi-dung-khoi-tao.md`) |
| `deploy/` | Docker Compose, Caddyfile, `.env.example` |
| `content/seed/` | Nội dung khởi tạo (FEAT-002): `manifest.json` + Markdown — danh mục, mẫu tài liệu, hướng dẫn, kiến thức viễn thông |
| `scripts/` | `init-env.sh`, `smoke-test.sh`, `backup.sh`/`restore.sh`/`backup-restore-drill.sh`, `av-scan.sh`/`av-scan-test.sh`, `upload-test.sh`, `apply-branding.sh`, `seed-content.sh` (+`seed_content.py`)/`seed-test.sh`, `package-release.sh`/`load-images.sh`; helper dùng chung `_common.sh`, `_admin_api.sh` |
| `docs/01_PRD.md` … `docs/11_Research.md` | Thiết kế đầy đủ cho Phase 2+ |
