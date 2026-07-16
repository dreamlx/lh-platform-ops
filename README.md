# LH Platform Ops — agent skill

An [agentskills.io](https://agentskills.io)-compatible skill that lets an AI agent (**Hermes**, **OpenClaw**, or any SKILL.md-aware agent) operate the **LH Enterprise** platform (LLM-gateway console) through the [`lh-ops`](https://github.com/dreamlx/lh-enterprise/tree/develop/packages/lh-ops) CLI.

> **Status:** v0.1.0 — MVP. The operator's agent runs queries (usage, billing, cache-coverage) and scoped writes (topup/refund, plan/token management) via `lh-ops`. The agent's own model is independent — point it at any provider (OpenRouter, …). This skill is about *operating* LH, not using LH as a model.

## Install (in your agent)

```bash
# Hermes
hermes skills install https://github.com/dreamlx/lh-platform-ops

# then, in the skill dir, bootstrap lh-ops + capture your token
./setup.sh
```

`setup.sh` auto-installs `lh-ops` from npm (`npm i -g lh-ops` — no monorepo clone, no build) and writes `~/.lh-ops/credentials.json` (api-base + scoped token). Ask your LH admin for a scoped token (`read:audit,read:billing,read:keys,read:members,read:orgs,write:billing,write:orgs`).

> **`hermes skills install` times out?** (proxy / GFW — Hermes's fetch doesn't use your system proxy.) Hermes auto-discovers any skill cloned into `~/.hermes/skills/`, so install directly:
> ```bash
> git clone https://github.com/dreamlx/lh-platform-ops ~/.hermes/skills/lh-platform-ops
> ```
> …then run `./setup.sh` in that dir as above.

## What it can do

| Area | Example ask → command |
|---|---|
| Usage | "how much has 甲方 used?" → `lh-ops org usage --org <id>` |
| Billing audit | "which models return cache?" → `lh-ops cache-coverage` |
| Monthly | "this month's statement" → `lh-ops org statement --org <id> --month 2026-07` |
| Credit | "top up 甲方 $50" → `lh-ops topup --org <id> --amount 50` (write — agent confirms first) |
| Catalog | "what models are available?" → `lh-ops models list` |

Full command reference + safety boundaries live in [`SKILL.md`](./SKILL.md).

## Safety model

- **Reads** run freely; **writes** (topup, pricebook activate, plan update, token revoke, org suspend) require the agent to confirm the exact target/amount with you first.
- The skill only exposes the sanctioned `lh-ops` surface — never server deploys, new-api channel/admin, or raw DB ops.
- Each operator gets a **scoped** platform token (not root); `dangerous:*` scopes stay web-only on the LH side.

## Repo history

This repo was briefly retired (2026-06-20) when LH dev/ops *docs* were consolidated into `lh-enterprise`. It's repurposed now as a **distributable skill install target** — a different need (a clean URL agents install from), not the dev/ops doc split it was retired for.
