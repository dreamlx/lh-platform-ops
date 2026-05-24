---
name: Cross-project work
about: Issue that touches both lh-enterprise AND new-api (or is pure ops)
title: '[cross] '
labels: cross-project
---

## Scope confirmation

Per the routing rule in `CLAUDE.md`:
- Single-project issues belong in their respective repo (`lh-enterprise` or `new-api`)
- This template is for work that **genuinely spans both** OR is pure ops/infra

If only one side is actually changing, redirect to the sub-project repo.

## Context

What needs to happen. Why now.

## Sub-project sub-tasks

| Side | Sub-task | Tracking link |
|---|---|---|
| LH | what LH needs to do | (link to lh-enterprise issue, if filed) |
| new-api | what new-api needs to do | (link to new-api issue, if filed) |
| ops (this repo) | what spans / coordinates | (this issue itself) |

## Acceptance

What "done" looks like end-to-end (not just one side).

## Coordination notes

- Who runs which side
- Order of operations
- Rollback plan if mid-coordination fails

## References

- Related ADRs (cite by repo + ADR number)
- Related runbooks
- Originating discussion (Slack / Feishu / customer ticket / postmortem)
