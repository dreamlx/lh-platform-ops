---
name: lh-platform-ops
description: "Operate the LH Enterprise platform (LLM gateway console): orgs, seat plans, subscriptions, credit usage, cache-coverage, pricebook, scanners, and reconciliation via the lh-ops CLI."
version: 0.2.0
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [lh, platform, ops, seat-plan, llm-gateway, console]
    related_skills: []
---

# LH Platform Ops

Operate the **LH Enterprise** platform — a multi-tenant Pure Seat Plan management plane on top of an LLM gateway (`new-api`). This skill drives `/api/platform/*` through the `lh-ops` CLI (`lh-ops@0.4.0+`). Use it when the user asks to query or manage orgs, seat plans, subscriptions, credit usage, price books, members, API keys, scanners, or billing reconciliation on LH.

## Prerequisites

- `lh-ops` CLI must be on PATH (`npm i -g lh-ops`). `./setup.sh [--site <name>]` installs it if missing and writes credentials with mode `0600`.
- **Credentials, two classes** (ADR-027 dual-mode):
  - **Operator JWT** via `lh-ops login --api-base <url> --email <email> --password <password> [--site <name>]` → persisted in `~/.lh-ops/credentials.json` (or `~/.lh-ops/credentials.<site>.json`). Works on **every** platform route, including `/platform/pricebook*` and `/platform/plans*`.
  - **Scoped service token** (`lh_pat_...`, issued by an operator via `lh-ops token issue --scopes ...`). Colon-form scopes: `read:orgs,read:billing,read:members,read:keys,read:audit,write:orgs,write:billing`. Works on `@RequireScope` routes (orgs / billing / members / keys / audit / reconciliation); receives `401` on `/platform/pricebook*` and `/platform/plans*`.
- **Multi-site isolation**: pass `--site <name>` (or set `LH_OPS_SITE=<name>`) to target `~/.lh-ops/credentials.<site>.json` cleanly without overwriting other sites. Missing site file fails closed with no fallback.

## Commands (`lh-ops@0.4.0`)

Run `lh-ops <command> --help` for exact flags. Global options: `--api-base <url>`, `--token <jwt-or-pat>`, `--site <name>`, `--json`.

**Auth & service tokens**
- `lh-ops login --api-base <url> --email <email> --password <pw> [--site <name>]`
- `lh-ops token list`
- `lh-ops token issue --scopes <csv> --label <name> [--expires-days <n>]`
- `lh-ops token revoke <tokenId>`

**Orgs, members, keys & usage (read + org provisioning)**
- `lh-ops org list [--status ACTIVE|SUSPENDED|CLOSED] [--near-limit] [--quiet-since-days <n>] [--expiring-within-days <n>]`
- `lh-ops org show <orgId>` — org details, active subscriptions, and month-to-date usage
- `lh-ops org usage --org <orgId>` — all-time credit reconciliation and per-model breakdown
- `lh-ops org members <orgId>` — members and seat subscription assignments
- `lh-ops org tokens <orgId>` — org API key inventory and sync state
- `lh-ops org create --name <name> --admin-email <email> --admin-name <name> [--plan <planId>]` (**WRITE**)

**Subscriptions & seat plans**
- `lh-ops subscription add <orgId> --plan-id <planId> --max-seats <n> --contract-start <iso> --commitment-end <iso> [--price-book-version <ver>]` (**WRITE**)
- `lh-ops subscription set-seats <orgId> <subId> --max-seats <n>` (**WRITE**; must be ≥ currently assigned seats)
- `lh-ops plan list [--family OFFICE|ADVANCED|CODING] [--status ACTIVE|ARCHIVED] --json`
- `lh-ops plan show <planId> --json` — includes `updatedAt` (used for `--if-match`)
- `lh-ops plan publish --file <dto.json>` (**WRITE**)
- `lh-ops plan update <planId> --file <dto.json> --if-match <updatedAt>` (**WRITE**)

**PriceBook, catalog & diagnostics**
- `lh-ops pricebook list --json`
- `lh-ops pricebook publish --file <dto.json>` (**WRITE**; clean DTO `{ version, effectiveFrom, modelPrices }`)
- `lh-ops pricebook activate <version> [--allow-removals]` (**WRITE**; forward-only)
- `lh-ops models list` — upstream canonical model catalog (`GET /platform/models`)
- `lh-ops cache-coverage` — platform-wide prompt-cache coverage audit by model
- `lh-ops scanners status` — background-scanner liveness (`billing-drift-scan` only per ADR-038 §5)
- `lh-ops audit query --from <iso> --to <iso> [--org <id>] [--action <prefix>] [--actor <str>] [--limit <n>]`
- `lh-ops reconcile --from <iso> --to <iso>` (**WRITE**, scope `write:billing`)

## Safety Boundaries (IMPORTANT)

- **READ commands** (`org list/show/usage/members/tokens`, `plan list/show`, `pricebook list`, `models list`, `cache-coverage`, `scanners status`, `audit query`): run freely and report results.
- **WRITE commands** (`org create`, `subscription add/set-seats`, `plan publish/update`, `pricebook publish/activate`, `token issue/revoke`, `reconcile`): **always state the exact target, parameters, and blast radius and get explicit user confirmation before executing.**
- **NEVER** bypass `lh-ops` to perform server deploys, direct `new-api` channel/admin mutations, raw DB edits, or expose `accessToken` / `tempPassword` / `lh_pat_` secrets in logs or replies.
- Billing uses unified internal **credits** (not USD balance top-ups).

## Operational Pitfalls

- **Always pass `--json` on `plan list` / `plan show`**: the human table renderer omits fields inside `quotas` (`model`, `window`, `dimension`).
- **Clean DTO for `pricebook publish`**: send only `{ version, effectiveFrom, modelPrices }` — strip `id`, `isActive`, `createdAt`, `updatedAt`. `pricebook activate` is forward-only and rejects model removals unless `--allow-removals` is explicitly passed.
- **Route differences**: `GET /health` sits at the host root (returns `{ status, version, db, newApi }`), whereas all API calls sit under `/api/*`. Platform login is `POST /api/platform/auth/login` (not `/api/auth/login`).
- **Node `undici` proxy behavior**: Node `fetch` inside `lh-ops` ignores `http_proxy` / `HTTPS_PROXY` env vars. If local TUN routing causes transient `fetch failed` errors, retry once or verify direct reachability with `curl --noproxy '*'`.
- **Single scanner by design**: `lh-ops scanners status` reports `billing-drift-scan` only (ADR-038 §5); legacy balance-model scanners were retired.
- **Token secrecy**: `lh-ops token issue` prints the `lh_pat_...` secret once; never echo secrets in summaries. The model the agent itself uses is independent of this skill.
