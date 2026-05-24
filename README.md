# lh-platform-ops

Launchhill platform operations workspace. **Not a deployable service.**

This repo is the home for work that spans both [`lh-enterprise`](https://github.com/dreamlx/lh-enterprise) (LH backend + console) and [`new-api`](https://github.com/dreamlx/new-api) (LLM gateway fork). Single-project concerns stay in their respective repos.

## Sub-projects

| Repo | Role | Local path |
|---|---|---|
| [`lh-enterprise`](https://github.com/dreamlx/lh-enterprise) | LH control plane (backend NestJS + web React + MCP server + SDK) | `../lh-enterprise/` |
| [`new-api`](https://github.com/dreamlx/new-api) | LLM gateway (Go fork) | `../new-api/` |
| `lh-platform-ops` (this repo) | Cross-project runbooks, deploy SOPs, infra docs, ops ADRs | `.` |

## What lives here

- `docs/deploy/` — canary + production deployment SOPs (touches both stacks)
- `docs/runbooks/` — time-bound procedures (go-live drills, incident response, channel ops)
- `docs/adr/` — Architecture Decision Records for **cross-project** decisions (single-project ADRs stay in the originating repo)
- `docs/infra/` — capacity planning, channel matrix, SLA tracking, monitoring config
- `scripts/` — scripts that touch multiple stacks (when added)
- `.github/ISSUE_TEMPLATE/` — three templates: LH-only / new-api-only / cross-project

## What does NOT live here

- LH or new-api application code → respective repos
- LH-specific ADRs (e.g. ADR-014 plan shape, ADR-017 sub routing) → `lh-enterprise/docs/adr/`
- `packages/lh-ops` MCP server (LH operator tooling) → `lh-enterprise/packages/lh-ops/` — **don't confuse with this repo's name**
- Customer-facing surfaces (SPA / API / SDK)
- Feishu bot service code (future; its own repo when built)

## Issue routing

Three-line rule:

```
Touches only LH code?           → lh-enterprise repo
Touches only new-api?           → new-api repo
Touches both, or only ops?      → this repo (lh-platform-ops)
```

## ADR location

```
Scope ≤ 1 project?              → that project's docs/adr/
Spans projects (or pure ops)?   → lh-platform-ops/docs/adr/
```

## Why a third repo

See [ADR-001](docs/adr/ADR-001-repo-establishment.md) for the full rationale. Short version: cross-project work was accumulating in `lh-enterprise` by default (e.g. issue [#319](https://github.com/dreamlx/lh-enterprise/issues/319) where 4 of 6 sections were new-api ops asks). That hurt session focus on both sides and made cross-project ADRs invisible to the new-api session. Splitting the workspace doesn't add complexity — it gives existing complexity a home.
