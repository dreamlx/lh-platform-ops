# lh-platform-ops — Claude Code session instructions

You are in the **Launchhill platform ops** session. This workspace is for work that **spans both** `lh-enterprise` (LH backend + console) and `new-api` (LLM gateway), or that is pure infra/ops (deploy, monitoring, SLA, capacity, incident response).

If the task is single-project, **redirect** the user to the appropriate sub-project session before starting work.

## Sub-project paths

| Repo | Path | Open a separate session there for deep code work |
|---|---|---|
| `lh-enterprise` | `../lh-enterprise/` | LH backend / web / packages |
| `new-api` | `../new-api/` | Go gateway |

You CAN read files from sub-projects by absolute path. You SHOULD NOT edit sub-project code from this session — file an issue or open the sub-project session.

## Boundary rules

**This session OWNS**:
- Runbooks (D7-D10 go-live, future incident SOPs)
- Deploy SOPs (canary + future production + future multi-instance)
- Cross-project ADRs (decisions that touch both stacks)
- Cross-project scripts (when added)
- Monitoring config, SLA tracking, capacity planning
- Ops issue triage (issues filed in this repo)

**This session does NOT OWN**:
- LH application code or LH-specific bug fixes
- new-api Go code or channel config changes
- Customer-facing features (SPA, API contracts)
- `packages/lh-ops` MCP server (that's LH code — `lh-platform-ops` repo and `packages/lh-ops` package are unrelated despite name overlap)
- Feishu bot service code (future; separate repo)

## Issue routing rule (apply when user asks "where do I file X?")

```
Touches only LH code?           → lh-enterprise
Touches only new-api?           → new-api
Touches both, or only ops?      → this repo
```

When in doubt, file here — it's easier to move an issue from ops than to coordinate two sub-projects on a misfiled issue.

## ADR location rule

```
Scope ≤ 1 project?              → that project's docs/adr/
Spans projects (or pure ops)?   → this repo's docs/adr/
```

## Common tasks + where they go

| Task | Right home |
|---|---|
| "Add a new-api channel" | new-api session (channel config) + this session if new ADR needed |
| "Deploy fix to canary" | this session (use `docs/deploy/canary-deploy-pattern.md`) |
| "LH backend bug" | lh-enterprise session |
| "Cross-project incident postmortem" | this session, `docs/runbooks/incidents/` |
| "Multi-instance new-api topology" | this session (cross-project ADR) |
| "Onboard a 10-seat customer" | this session (runbook); execution touches LH provisioning + new-api channel verification |

## Memory

Your memory lives at `/Users/dreamlinx/.claude/projects/-Users-dreamlinx-Projects-NetBeansProjects-lh-platform-ops/memory/` (or `-LH-projects-lh-platform-ops/memory/` if dirs have been reorganized).

Memory hygiene rules from global CLAUDE.md apply. Cross-project facts that USED to live in `lh-enterprise` session memory (canary deploy pattern, new-api system token + infra access, new-api API contract) belong **here** going forward. LH session memory may keep short reference pointers but the canonical entry is here.

## Anti-patterns (don't do)

- Don't symlink sub-projects into this repo
- Don't add sub-projects as git submodules
- Don't duplicate ADRs across repos — link out from the sub-project README if needed
- Don't pull LH or new-api code in here; if a script needs cross-project state, fetch via API / SSH, don't vendor source
- Don't ship customer-facing docs from here (those live in `lh-enterprise/docs/`)

## Core dev principles inherited from global

- TDD when adding scripts
- Verify infrastructure before claiming "done" (e.g. don't say "deployed" before `curl` returns expected)
- Use precise verbs (no 落盘 / 落地 / 赋能 / leverage / holistic)
- KISS — don't add scaffolding without 3+ real reuse signals

## Live decisions log

Major decisions captured as ADRs in `docs/adr/`. Current:

- [ADR-001](docs/adr/ADR-001-repo-establishment.md) — Why this repo exists; boundary rules
