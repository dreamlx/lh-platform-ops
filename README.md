# lh-platform-ops — RETIRED (2026-06-20)

This repo is retired. dev/ops repo separation is a human-org artifact with no
benefit to an agent — one session spans all repos.

Everything moved into **lh-enterprise**:

- Deploy SOP → `lh-enterprise/docs/deploy/canary-deploy-pattern.md`
- V2 cutover runbook → `lh-enterprise/docs/deploy/canary-v2-cutover-runbook.md`
- Runbooks → `lh-enterprise/docs/runbooks/`
- Reference memories (canary infra, new-api V2 contract) → lh-enterprise session memory

Routing now: LH code/docs/ops/deploy → `lh-enterprise`; new-api code → `dreamlx/new-api`.

See `lh-enterprise` memory `feedback_ai_ops_one_session_not_human_split` for the full arc (split → DOC-ONLY → retired).
