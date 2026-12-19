> **ARCHIVED (2026-12-19)**: This standalone skill repository has been consolidated directly into the [`lh-ops`](https://www.npmjs.com/package/lh-ops) npm package (`lh-ops@0.5.0+`, ADR-029 2026-12-19 revision).
>
> Install and sync the skill via:
> ```bash
> npm install -g lh-ops
> lh-ops skill install
> ```

# LH Platform Ops — Agent Skill

An [agentskills.io](https://agentskills.io)-compatible skill that lets an AI agent (**Hermes**, **OpenClaw**, or any `SKILL.md`-aware agent) operate the **LH Enterprise** Pure Seat Plan console through the [`lh-ops`](https://github.com/dreamlx/lh-enterprise/tree/develop/packages/lh-ops) CLI (`lh-ops@0.4.0+`).

> **Status:** `v0.2.0` — aligned with ADR-038 Pure Seat Plan & `lh-ops@0.4.0`. The operator's agent runs read diagnostics (orgs, seat utilization, credit usage, cache-coverage, scanners, audit) and explicit-confirmation writes (org creation, seat subscription updates, pricebook/plan publishing, reconciliation). The agent's own LLM provider is completely independent of LH.

## Install

```bash
# Hermes
hermes skills install https://github.com/dreamlx/lh-platform-ops

# Bootstrap lh-ops from npm + save credentials (optional --site <name>)
cd ~/.hermes/skills/lh-platform-ops
./setup.sh
```

> If `hermes skills install` hits proxy/network timeouts, clone directly into `~/.hermes/skills/lh-platform-ops` and run `./setup.sh`.

## What It Can Do

| Area | Example ask → command |
| --- | --- |
| Org & seats | "which orgs are near their seat limit?" → `lh-ops org list --near-limit` |
| Credit usage | "how many credits has Acme used?" → `lh-ops org usage --org <id>` |
| Seat adjustment | "raise Acme's seats to 30" → `lh-ops subscription set-seats <orgId> <subId> --max-seats 30` (write — confirms first) |
| Billing audit | "which models return prompt cache?" → `lh-ops cache-coverage` |
| Scanner health | "is the drift scanner healthy?" → `lh-ops scanners status` |
| Model catalog | "what upstream models are available?" → `lh-ops models list` |

Full command reference, dual-mode auth rules (Operator JWT vs scoped `lh_pat_`), and safety boundaries live in [`SKILL.md`](./SKILL.md).

## Safety Model

- **Reads** run freely; **writes** (`org create`, `subscription add/set-seats`, `plan publish/update`, `pricebook publish/activate`, `token issue/revoke`, `reconcile`) require explicit user confirmation with exact target and parameters.
- Only exposes the sanctioned `lh-ops` CLI surface — never server deploys, direct `new-api` channel edits, or raw database mutations.
- Multi-site credentials are isolated via `--site <name>` (`~/.lh-ops/credentials.<site>.json`, mode `0600`).
