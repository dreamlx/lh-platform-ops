---
name: Ops incident or postmortem
about: Production issue or near-miss requiring cross-stack response
title: '[ops] '
labels: incident
---

## Detection

- When detected
- How detected (alert / customer report / proactive probe)
- Severity (S1 service down / S2 degraded / S3 quality / S4 minor)

## Impact

- Customers affected (count or "all")
- Duration
- Surface (paid sub / base sub / specific model / channel / org)

## Timeline

```
HH:MM  event
HH:MM  next event
...
```

## Root cause (after triage)

What broke + which stack (LH / new-api / infra / upstream)

## Mitigation

What was done to stop the bleed.

## Permanent fix

- Issue(s) filed in respective sub-project repos for code fixes
- Runbook updates filed here

## Action items

- [ ] code fix in <repo>#<issue>
- [ ] runbook update: `docs/runbooks/...`
- [ ] monitoring gap closure: `docs/infra/...`
- [ ] postmortem doc: `docs/runbooks/incidents/YYYY-MM-DD-<slug>.md`
