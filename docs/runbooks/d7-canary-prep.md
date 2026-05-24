# Runbook — D7 canary closed-loop validation

Procedural reference for the D7 step of the 10-seat customer go-live drill. Companion to the [LH e2e plan](https://github.com/dreamlx/lh-enterprise/blob/main/docs/pm-review/10seat-customer-e2e-plan-2026-05-23.md) (which lives in `lh-enterprise` because it predates this repo).

**Status**: Executed once 2026-05-24 — PASSED 8/8. See [#319 comment](https://github.com/dreamlx/lh-enterprise/issues/319#issuecomment-4527127394) for the live result.

## What D7 validates

5 keys × 3 models = 15 happy-path calls + F4/F6/F8 piggyback failures, against the 6-dimension sign-off bar codified in `10seat-customer-e2e-plan-2026-05-23.md §4.2`.

## Prerequisites

- `lh-enterprise` post-#338 deployed to canary (PATCH + POST DTOs accept `isBaseTier` + 0-price)
- Demo / Launch Smoke org already has base subscription seeded (D6 deliverable)
- Active PriceBook contains the D7 paid models OR is replaceable forward-only
- Canary new-api has channels for: `deepseek-v4-pro`, `qwen-max`, `deepseek-v4-flash`
- Canary at-rest: `ssh root@172.235.205.45` + `docker compose ps` shows healthy

## Scripts

Both scripts live in `lh-enterprise/scripts/e2e/` (cross-project but invoked from LH side):

| Script | What it does |
|---|---|
| `d7-prepare.sh` | API-path bootstrap: create `2026-05-d7` PB, `Demo D7 Paid` plan, paid sub on Demo, 5 fresh keys. Idempotent. Writes `/tmp/d7-keys.txt` + `/tmp/d7-state.json` |
| `d7-happy-path.sh` | 15 calls + F6/F8 piggyback; queries Postgres for routing/cost/callback verification; outputs 6-dim sign-off report |

## Execution

```bash
cd ~/Projects/.../lh-enterprise         # adjust path
./scripts/e2e/d7-prepare.sh             # ~30s; idempotent
./scripts/e2e/d7-happy-path.sh          # ~75-100s
```

Expected end state:

```
=== D7 sign-off summary (~75s elapsed) ===
  PASSED checks: 8 / 8 (6 dims + F6 + F8)
  FAILED checks: 0
  Happy-path HTTP success: 15/15
  Non-200 detail: (none)

✅ D7 sign-off PASSED — proceed to D8 (F1/F2/F3/F5/F7/F9/F10)
```

## Sign-off bar (6 dimensions)

| # | Dimension | Strict criteria | Deviation handling |
|---|---|---|---|
| 1 | HTTP code | 15/15 = 200 | Non-200 → stop, attribute via §4.2.1 layer table, no single-case retry |
| 2 | Sub routing | 100% correct (ADR-017 §2 — base model → base sub, paid model → paid sub) | Any miss → stop (regression on a known-fixed bug) |
| 3 | Callback arrival | usage_logs row count = 15, p99 ≤ 5s | <15 → new-api callback bug, stop |
| 4 | Channel distribution | recorded, not blocking | Fallback firing OK; report mandatory |
| 5 | Cost sanity | base=0, paid>0; ±1% audit deferred to bookkeeping | Out of expected sign → settle bug or PB config issue |
| 6 | reasoning_content | present in deepseek calls (ADR-018 passthrough) | Missing → relay schema bug |

## Piggyback failure modes

| Probe | Trigger | Expected | Recover |
|---|---|---|---|
| F6 | UPDATE plans SET quotas='[]' on paid sub's plan, then call paid model | HTTP 402 `model_not_covered` (LH semantics; not 403) | Script restores quotas **before** asserting |
| F8 | POST with `model: gpt-9000-imaginary` | HTTP 402 same shape, `param: gpt-9000-imaginary` | n/a — pure read probe |
| F4 | `docker compose stop new-api` | HTTP 502/504, client-readable error | Manual ops only (per external-dep boundary rule) |

## On failure — attribution

If any dimension fails, do not retry the single bad call. Instead:

1. Grep `request_id` from the failing call's response body
2. Look up `usage_log` + new-api log for that request_id
3. Attribute by HTTP code:

| Code | Suspect layer |
|---|---|
| 502 / 504 | new-api or upstream |
| 402 / 403 / 429 | LH preCheck (quota / coverage / rate) |
| 401 | token sync / auth |
| 500 | LH internal bug |
| timeout | upstream slow path |

4. Fix root cause → rerun ALL 15 calls (reproducible clean pass, not statistical pass)

## What this runbook does NOT do

- F1 / F2 / F3 (upstream channel mute) — D8 scope, needs ops coordination with new-api channel config
- F4 (new-api stop) — D8 scope, controlled ops window
- F5 / F7 / F9 / F10 — D8 scope per `10seat-customer-e2e-plan §5`
- New-API channel verification — separate `new-api` session concern; this runbook assumes channels are healthy

## Output artifacts (for postmortem)

After a run, capture:
- Full stdout of `d7-happy-path.sh`
- `/tmp/d7-state.json` snapshot (PB version + plan_id + sub_id)
- Sample channel distribution from the routing breakdown section

These get attached to the D7 sign-off comment on the originating issue (today, that's #319 in `lh-enterprise`).

## Re-use beyond D7

Same script shape can be adapted for:
- Post-incident validation (after a callback bug fix, run again to confirm)
- Monthly health probe (cheap canary smoke; 15 calls + auto cleanup)
- Pre-prod cutover validation (before flipping new-api binding from `0.0.0.0:3001` to docker-internal)

If we end up running this repeatedly, factor the per-call probe + routing-assert into a reusable library; current shape is one-off-flavored.
