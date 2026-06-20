# Canary V2 platform-auth cutover runbook (ADR-024)

**One-time cutover** of canary from the legacy no-auth new-api external API to
the V2 platform-auth contract (`X-Platform-Id`/`X-Platform-Sk`). After this,
the new-api `/api/user/external/*` + `/api/v2/external/*` endpoints require
platform auth, and LH must send the platform headers.

For the generic LH deploy mechanics (server-side `docker build`, `.env`,
migrate, container swap) see [`canary-deploy-pattern.md`](./canary-deploy-pattern.md).
This runbook only adds the **V2-specific cutover** on top.

- **LH side**: ADR-024 in `lh-enterprise/docs/adr/`. Code merged + flag-gated;
  default (no platform creds) = legacy, so develop already deployed in legacy
  mode is safe. This runbook flips the flag.
- **new-api side**: owned by the new-api session. Binary, platform registration,
  upstream catalog are new-api's responsibility — the commands below are the
  agreed interface, not a re-spec.

Host: `ssh lh-canary` (Tailscale `100.89.8.49` / public `172.235.205.45`, user
`root`). LH stack: `/opt/lh-enterprise/`. new-api stack: `/root/new-api/`.

---

## State at time of writing (2026-06-20)

- LH code ready: develop `20e11b8` (ADR-024 flag-gated, CI + webapp-e2e green).
- new-api **running** container: `new-api:lh-main` (`02fb389`, healthy ~34h) —
  legacy no-auth external API. **Live LH unaffected** until the binary is swapped.
- new-api **staged** image to cut to: **`new-api:lh-main-staged-6cf3b0531`**
  (`9f40717e434b`, includes new-api **#4** — the V2 token-delete / 403-on-revoked
  path). ⚠️ The older `staged-27bff294c` is **stale**: it lacks #4, so smoke #4
  would fail. **Cut to `6cf3b0531`.**
- canary `lh` platform: **not yet registered** (registered during the cutover).

## The hazard: this is a synchronized switch

- Old binary (no-auth) ⟷ LH-legacy (flag off): compatible (today's state).
- New binary (V2-auth) ⟷ LH-flag-on + registered platform: compatible (target).
- Any **mixed** state 401s: new binary + LH-legacy → every LH→new-api call 401s.

Order is therefore **binary-first** (platform registration needs the V2 binary
running), with an unavoidable short window where live LH 401s. Canary is demo
orgs / low traffic, so a minutes-long window is acceptable. Pre-build the LH
images first (step 1c) so the closing deploy is just migrate + swap.

---

## 1. Pre-flight (no live impact)

```bash
ssh lh-canary

# a. Backups. Migrations in this batch are additive (ADD COLUMN w/ default +
#    CREATE TABLE) — no DB rollback needed — but snapshot both DBs anyway.
mkdir -p /root/backup
cd /opt/lh-enterprise && docker compose -f compose.prod.yml exec -T postgres \
  pg_dump -U lh lh_enterprise > /root/backup/lh-$(date +%Y%m%d-%H%M).sql
# new-api DB dump: per new-api session's own backup step.

# b. Confirm the staged image is present and is the #4 build.
docker image ls | grep -E 'new-api:lh-main(-staged)?'   # expect lh-main (running) + lh-main-staged-6cf3b0531

# c. Pre-build LH images on develop (does NOT swap containers — shrinks the window).
cd /opt/lh-enterprise && git fetch --all && git checkout develop && git pull --ff-only
docker compose -f compose.prod.yml build backend web
```

## 2. Switch new-api binary + register the `lh` platform  *(new-api session / ops)*

Window opens at the `up -d`: live LH starts 401ing until step 3 finishes.

```bash
# a. Retag-swap to the #4 staged image, keeping a dated rollback tag.
cd /root/new-api
docker tag new-api:lh-main new-api:lh-main-pre-$(date +%Y%m%d)
docker tag new-api:lh-main-staged-6cf3b0531 new-api:lh-main
docker compose up -d new-api

# b. Register the `lh` platform on the now-V2 binary. The container reuses the
#    existing canary new-api DB (admin already exists — no /api/setup).
#    Reach the API via docker exec inside the container OR the Tailscale IP
#    100.89.8.49:3001 — NOT host localhost:3000.
#    Log in as the canary new-api admin → POST /api/admin/v2/platforms
#    {"platform_id":"lh","name":"LH Console (canary)"} → capture platform_sk (pk_…, one-time).
```

(The setup→login→create-platform sequence is the same one scripted + validated
in `lh-enterprise/.github/scripts/newapi-ci-bootstrap.sh`.)

## 3. Flip LH to V2 + deploy  *(closes the window)*

```bash
# Edit /opt/lh-enterprise/.env — add the platform creds (sk is a secret, env-only):
#   NEW_API_PLATFORM_ID=lh
#   NEW_API_PLATFORM_SK=<pk_… from step 2b>

cd /opt/lh-enterprise && scripts/deploy-server.sh develop   # migrate + swap + health
```

---

## 4. Post-cutover smoke (each must show evidence, not just "ran")

| # | Check | Pass criterion |
|---|-------|----------------|
| 1 | **Auth enforced (closes the hole)** | `POST /api/user/external/sync` with **no** platform header → **401**. Previously: anyone could create a new-api user. |
| 2 | **org create → syncUser** | `lh-ops` provisions a demo org → success (V2 syncUser, no 401/500). |
| 3 | **key mint → relay 200** | New key hits the canary relay → real completion. **Use model `minimax-m2` or `glm-5.1-fp8`; do NOT use `glm-4.7*`** (upstream catalog drift → false 503). |
| 4 | **revoke → relay 403** | Revoke a key, then relay immediately → single-shot **403 `api_key_revoked`**, no 502. new-api side satisfies this on `6cf3b0531` (#4); LH side is the #510 fix. ADR-024 names revocation as the thing to watch. |
| 5 | **callback billing** | After a relay, usage settles via `/api/v2/external/logs` (V2 pull path) → ledger row appears. |
| 6 | **seat-billing regression** | The dual-window weighted seat billing validated on 0.7.3 canary still settles correctly. |

## 5. Rollback (any smoke fails)

Migrations are **additive** — no DB rollback.

```bash
# LH back to legacy: remove the two platform-cred lines from /opt/lh-enterprise/.env, then
cd /opt/lh-enterprise && scripts/deploy-server.sh develop      # legacy Bearer again

# new-api back to the pre-cutover binary:
cd /root/new-api
docker tag new-api:lh-main-pre-$(date +%Y%m%d) new-api:lh-main
docker compose up -d new-api
```

Both sides return to the pre-cutover state (old binary + LH legacy).

---

## Notes / follow-ups

- **CI pin drift**: `lh-enterprise/.github/workflows/webapp-e2e.yml` pins
  `NEW_API_REF=27bff294c`. Canary will run `9f40717e` (`6cf3b0531`, +#4). Bump
  the CI pin to `9f40717e` so the e2e tier tests the same binary canary runs.
- **CHANGELOG**: `lh-enterprise` `[Unreleased]` is empty for the 40-commit batch
  since 0.7.3 (ADR-022/023/024 + EA umbrella). Populate before tagging a prod release.
- After a clean canary soak, prod cutover follows the same order.
