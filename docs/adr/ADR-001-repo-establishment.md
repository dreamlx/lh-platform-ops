# ADR-001 — Establish `lh-platform-ops` as a third top-level repo

- **Status**: Accepted (2026-05-24)
- **Scope**: Cross-project (touches lh-enterprise, new-api, and infra)
- **Supersedes**: None (this is the genesis ADR for this repo)

## Context

The Launchhill platform consists of two sibling code repos:

- `lh-enterprise` — LH control plane (NestJS backend + React web + MCP server + SDK packages)
- `new-api` — LLM gateway (Go service, fork of upstream new-api)

Through D0-D6 of the 10-seat customer go-live (issue [#319](https://github.com/dreamlx/lh-enterprise/issues/319) and the related thread), a pattern emerged: cross-project work was accumulating in `lh-enterprise` by default. The most visible example is issue #319 itself — opened on `lh-enterprise` but with 4 of 6 sections (channel matrix, token contract, callback retry, SLA commitment) addressed to new-api ops.

This caused three concrete frictions:

1. **Session focus**: the LH Claude Code session was loading new-api docs + canary infra context that wasn't relevant to LH code work; the new-api session never had visibility into #319-class issues.
2. **Memory drift**: facts like "canary docker images are local-only tags, built server-side" lived in `lh-enterprise` session memory; the new-api session needed the same fact but had no path to it.
3. **ADR location**: cross-project decisions (e.g. response schema passthrough, network isolation cutover) lived in `lh-enterprise/docs/adr/` despite implicating both stacks. The new-api side could not discover them without browsing the other repo.

Two structural changes were considered:

- **(a)** Add cross-project content to `lh-enterprise/docs/ops/` as a subfolder. Cheap, but only moves the problem 1 meter — new-api session still doesn't see it.
- **(b)** Merge the two repos into a monorepo. Too invasive; new-api is upstream-tracked, monorepo would lose upstream sync ability.
- **(c)** Create a third repo for cross-project concerns. Investment ~2 hours one-time + filing discipline going forward.

## Decision

Adopt **option (c)**: create `lh-platform-ops` as a third top-level repo, with explicit boundary rules and an issue-routing convention.

### Boundary rules

**`lh-platform-ops` OWNS**:

- Runbooks for time-bound procedures (D7-D10 go-live drills, future incident SOPs)
- Deploy SOPs (canary; future production; future multi-instance)
- Cross-project ADRs
- Cross-project scripts (when added)
- Monitoring config, SLA tracking, capacity planning, channel matrix
- Cross-project issue triage

**`lh-platform-ops` does NOT OWN**:

- LH application code or LH-specific ADRs
- new-api Go code or channel config
- Customer-facing surfaces (SPA / API / SDK)
- `packages/lh-ops` MCP server (that's LH code; the name overlap is unfortunate but the package is operator-tooling code for LH, not workspace docs)
- Feishu bot service (future; separate repo when built)

### Issue routing rule

Three-line decision table, applied when filing a new issue:

```
Touches only LH code?           → lh-enterprise
Touches only new-api?           → new-api
Touches both, or only ops?      → lh-platform-ops
```

### ADR location rule

```
Scope ≤ 1 project?              → that project's docs/adr/
Spans projects (or pure ops)?   → lh-platform-ops/docs/adr/
```

ADRs that were authored in `lh-enterprise/docs/adr/` BEFORE this ADR (ADR-001 through ADR-018 there) stay in place even when cross-project — moving them would break inbound links and rewrite history. Future cross-project ADRs land here.

## Rationale — why three sessions over two

The cognitive load per Claude Code session is bounded by the CLAUDE.md + memory + working directory. Cross-project work doubles that load. Splitting into three sessions:

- LH session: deep on LH code; doesn't have to track infra state
- new-api session: deep on Go gateway; doesn't have to track LH provisioning logic
- ops session: tracks both at a coordination layer; doesn't need either codebase loaded for runbook work

This matches a real axis-of-change separation:

| Axis of change | Primary repo | Sessions affected |
|---|---|---|
| Customer feature (member CRUD, usage UI) | lh-enterprise | LH only |
| Platform operator workflow (plan/PB/sub) | lh-enterprise | LH; ops uses MCP |
| Customer-facing SDK | lh-enterprise/packages | LH |
| new-api channel config / upstream routing | new-api | new-api only |
| Cross-stack ops (deploy, monitor, SLA, multi-instance) | lh-platform-ops | ops |
| Feishu bot automation (future) | future feishu-bot | feishu-bot |

## What this is NOT

- **Not a deploy target.** `lh-platform-ops` ships no service. It is docs + scripts + tracking only.
- **Not a "platform admin" SPA.** Platform operator UI today is the `packages/lh-ops` MCP server consumed via Claude Code or curl. A real SPA is only justified if platform operator scales beyond 1-2 people; until then, MCP serves the role.
- **Not a monorepo umbrella.** Sub-projects are not vendored, submoduled, or symlinked into this repo. Independence is preserved.

## Anti-patterns rejected during decision

- **Symlinks** of sub-projects into a workspace dir — fragile across machines, breaks CLAUDE.md inheritance reasoning
- **Git submodules** — sync overhead exceeds benefit; doesn't add session-level visibility
- **GitHub Project board** as the only mechanism — useful for issue aggregation but does not solve the runbook/ADR/memory location problem; defer
- **Pre-emptive split** of `web/` into `web-customer` + `web-platform` — platform SPA does not exist; MCP suffices indefinitely for solo-operator scale
- **Pre-emptive creation** of `feishu-bot` repo — manual Feishu flow runs for the foreseeable future; build the repo when the bot is real

## Migration scope (one-shot)

Items moving out of `lh-enterprise` into `lh-platform-ops`:

| Item | From | To |
|---|---|---|
| Canary deploy pattern | LH session memory `reference_canary_deploy_pattern.md` | `lh-platform-ops/docs/deploy/canary-deploy-pattern.md` (canonical) + a short pointer in LH memory |
| new-api API contract | LH session memory `reference_new_api_v2_contract.md` | `lh-platform-ops/docs/infra/new-api-contract.md` (canonical) + a short pointer in LH memory |
| Cross-project credentials (new-api system token, canary infra access) | LH session memory `reference_canary_credentials.md` (mixed) | Split: LH-org-creds stay in LH memory; cross-project creds move to ops session memory |
| D7-D10 go-live plan + runbook | `lh-enterprise/docs/pm-review/10seat-customer-e2e-plan-2026-05-23.md` | Stays in lh-enterprise for now (D7 docs are referenced in #319); future go-live cycles author runbooks here directly |
| Future cross-project ADRs | n/a (going forward only) | `lh-platform-ops/docs/adr/` |

Items NOT moving:

| Item | Stays at | Reason |
|---|---|---|
| ADR-008 (LH proxy + new-api atomic execution) | `lh-enterprise/docs/adr/` | Authored from LH perspective, historical; ops references via link |
| ADR-014 / ADR-017 (sub routing) | `lh-enterprise/docs/adr/` | LH-internal data model decisions |
| `scripts/e2e/d7-*.sh` | `lh-enterprise/scripts/e2e/` | Today calls only LH API; will move with companion D8 scripts if those need to invoke new-api API |
| `packages/lh-ops` MCP server | `lh-enterprise/packages/lh-ops/` | LH operator tooling code; not workspace docs |

## Consequences

**Positive**

- Each session has a bounded context — Claude can load CLAUDE.md + memory without bleed
- New work has a clear filing rule (3-line decision table)
- Cross-project facts have a single canonical home
- new-api session gains visibility into cross-project ADRs (by referring to this repo)

**Negative**

- One additional repo to maintain (cost: minimal for docs-only)
- A discipline-dependent boundary — if filing rule isn't followed, drift recurs in a new shape
- Slight name confusion with `packages/lh-ops` (mitigated by explicit callout in CLAUDE.md + README)

## How to apply going forward

When a new issue or ADR appears, run it through the three-line decision table at the top. Default to filing here if uncertain — moving an issue from ops to a sub-project is cheaper than the reverse.

Quarterly: review whether the boundary still feels right. If single-project sessions consistently end up needing ops-memory facts they can't reach, that's signal to either (a) duplicate the fact into sub-project memory, or (b) restructure the boundary.

## References

- Cross-project handoff that crystallized this decision: [#319](https://github.com/dreamlx/lh-enterprise/issues/319)
- Companion repo: [`lh-enterprise`](https://github.com/dreamlx/lh-enterprise)
- Companion repo: [`new-api`](https://github.com/dreamlx/new-api)
