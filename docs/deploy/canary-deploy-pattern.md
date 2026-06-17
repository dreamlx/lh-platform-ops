# Canary deploy pattern

**Canonical home for the canary deployment SOP.** Previously lived in `lh-enterprise` session memory; promoted here on 2026-05-24 per ADR-001.

Canary host: `launchhill.com` (Linode `172.235.205.45`, Tailscale `100.89.8.49`).

## TL;DR — the deploy IS server-side `docker build`, NOT `make release PUSH=1`

The Makefile's `make release VERSION=x PUSH=1` and `make upgrade` are written for a ghcr.io-push pattern, but **the actual canary doesn't use them**. The pattern is:

1. Push tag (or just merge to main)
2. On canary box: `git fetch && git checkout main && docker build`
3. Update IMAGE_TAG in canary `.env`
4. Migrate (if schema changed)
5. `docker compose up -d backend [web]`

Local-only image tags (`lh-enterprise/backend:0.2.0` with no registry prefix) are intentional — `.env` has `IMAGE_REGISTRY=lh-enterprise` (no slash), so compose resolves `${IMAGE_REGISTRY}/backend:${IMAGE_TAG}` to a local tag.

## SSH routes

- **Primary**: `ssh lh-canary` (alias in `~/.ssh/config`, Tailscale `100.89.8.49`, user `root`) — stable
- **Fallback**: `ssh lh-canary-public` (public IP `172.235.205.45`, user `root`) — flaps under network instability
- **DO NOT** use the historical `ssh canary` alias — it was removed 2026-05-17 because it pointed at a different project's canary

The canary box also runs an unrelated `postgres:15` + `redis:latest` (out-of-scope per project boundary; do not touch).

## Canary filesystem state

```
/opt/lh-enterprise/                  ← host-managed (compose + env, no source)
├── compose.prod.yml
└── .env
    IMAGE_REGISTRY=lh-enterprise
    IMAGE_TAG=0.7.3                   ← current (was 0.2.0 when this doc was written)
    POSTGRES_PASSWORD=...
    NEW_API_BASE_URL=http://...
    NEW_API_SYSTEM_TOKEN=...

/opt/lh-enterprise-src/              ← ★ THE BUILD TREE (git checkout). Use this.
├── backend/
├── web/
└── ...
/root/lh-enterprise-src/             ← legacy checkout, kept in sync; NOT the build tree

DB volume: lh-postgres-data          ← persists across re-deploys
```

> **Git auth — fixed 2026-06-17 (#461).** Both src trees originally had HTTPS
> remotes with **no credentials**, so `git fetch` failed (`could not read
> Username`) — the 0.7.3 release had to rsync source from the laptop as a
> workaround. Now fixed with a **read-only SSH deploy key**: `/root/.ssh/id_lh_deploy`
> (repo deploy key `lh-canary-deploy`), `~/.ssh/config` points github.com at it,
> and both remotes are `git@github.com:dreamlx/lh-enterprise.git`. `git pull`
> works again. If it ever breaks: `gh repo deploy-key list -R dreamlx/lh-enterprise`,
> re-add the box's `/root/.ssh/id_lh_deploy.pub`.

## Release sequence

### 1. Laptop side (release / hotfix)

```bash
# Merge develop → main, push
git checkout main
git merge --no-ff develop -m "release: vX.Y.Z — <summary>"
git push origin main

# (Optional) tag
git tag -a vX.Y.Z -m "Release vX.Y.Z"
git push origin vX.Y.Z
```

> `make release VERSION=x PUSH=1` will build local images AND try to push to ghcr.io. The push fails unless a PAT with `write:packages` is set, but the push is unnecessary — the canary build below is the only thing that matters.

### 2. Canary side — backend rebuild

```bash
ssh root@172.235.205.45 'cd /opt/lh-enterprise-src && \
  git fetch origin --tags && \
  git checkout main && \
  git pull --ff-only && \
  docker build -f backend/Dockerfile \
    -t lh-enterprise/backend:X.Y.Z \
    -t lh-enterprise/backend:latest \
    backend/'
```

> **SSH route flaps.** Tailscale (`100.89.8.49`) and even the public IP drop
> intermittently — retry, or use `ssh root@172.235.205.45` directly. The canary
> is **amd64**; you cannot build the image on an Apple-silicon laptop and ship it.
> The build must run on the box.

Typical wall-clock: 2-3 min on the canary box.

### 3. Canary side — web rebuild (only if frontend changed)

```bash
ssh root@172.235.205.45 'cd /root/lh-enterprise-src && \
  docker build -f web/Dockerfile \
    -t lh-enterprise/web:X.Y.Z \
    -t lh-enterprise/web:latest \
    web/'
```

### 4. Ship compose.prod.yml changes (only if needed)

```bash
scp compose.prod.yml root@172.235.205.45:/opt/lh-enterprise/compose.prod.yml
```

### 5. Bump IMAGE_TAG

```bash
ssh root@172.235.205.45 'sed -i "s/^IMAGE_TAG=.*/IMAGE_TAG=X.Y.Z/" /opt/lh-enterprise/.env'
```

For "rebuild current tag in place" (e.g. small hotfix without version bump), skip this — the rebuild already overwrote the tag.

### 6. Migrate (only if schema changed)

```bash
ssh root@172.235.205.45 'cd /opt/lh-enterprise && \
  PW=$(grep "^POSTGRES_PASSWORD=" .env | cut -d= -f2-) && \
  docker compose -f compose.prod.yml run --rm \
    -e DATABASE_URL="postgresql://lh:$PW@postgres:5432/lh_enterprise?schema=public" \
    backend npx prisma migrate deploy'
```

### 7. Roll containers

```bash
ssh root@172.235.205.45 'cd /opt/lh-enterprise && \
  docker compose -f compose.prod.yml up -d backend [web]'
```

Compose detects the new image (same tag, different sha) and recreates.

### 8. Verify from laptop

```bash
# Liveness — platform login should return a JWT
curl -fsS -X POST https://launchhill.com/api/platform/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"email":"admin@launchhill.com","password":"<see ops memory>"}' \
  | jq -r '.data.accessToken' | head -c 20

# Container ages (confirm it's the new one)
ssh root@172.235.205.45 'docker ps --filter name=lh-enterprise --format "table {{.Names}}\t{{.CreatedAt}}\t{{.Status}}"'

# Smoke
make smoke-canary URL=https://launchhill.com
```

## Don't use

| Tool | Why not |
|---|---|
| `make upgrade HOST=... TAG=...` | `scripts/upgrade.sh` does `docker compose pull` which fails on local-only image tags |
| `make release VERSION=x PUSH=1` | Builds locally AND tries to push to ghcr.io which fails. Local build alone works but the push step exits non-zero |

## Lessons (historical)

- **2026-05-15**: Initially assumed `make release PUSH=1` was the deploy path, hit the ghcr.io auth wall, was about to plumb a PAT. Wrong. The right move next time an auth/registry step fails on first canary deploy: **check `/root/lh-enterprise-src/` + `docker images` on the canary first** to confirm whether the in-place build pattern is what's actually in use, before adding any registry plumbing.
- **2026-06-17** (0.7.3 release): the broken git fetch (now fixed, see Git auth above) cost a detour. Also confirmed for anyone driving the **operator/provisioning** side from a laptop:
  - `launchhill.com` is fronted by **Cloudflare** (HTTPS terminates there); the origin box publishes **HTTP `:80` only** (no `:443`). Reach the API at `https://launchhill.com` — *not* the origin IP on 443.
  - The `lh-ops` CLI `--api-base` **must include `/api`** (`https://launchhill.com/api`) — nginx only proxies `/api/*` and `/v1/*`. Without it you get nginx `405`.
  - A local Clash/Surge proxy (`:7890`) hijacks `curl` and makes `remote_ip` show `127.0.0.1`; node/undici ignores it. Pass `curl --noproxy '*'` for canary calls.
  - Customer-provisioning runbook lives in `lh-enterprise/docs/runbook.md` §13.

## new-api side (separate, but co-located on the same canary host)

new-api runs from `/root/new-api/` with its own `docker compose`. LH calls it via `NEW_API_BASE_URL` (currently `http://172.235.205.45:3001`, will move to docker-internal network per #319 §4.2.1 production cutover).

new-api deploy SOP is the new-api team's concern; if a multi-stack rollout needs both, this doc will be extended with a coordinated sequence at that point.

## Future work (not yet a runbook)

- Production cutover sequence (loopback / shared-network for new-api) — #319 §4.2.1
- Multi-instance new-api topology — when this happens, new ADR + new runbook here
- Zero-downtime deploy (current is restart-style; 99.0% SLA accepts brief windows) — only needed at 99.5%+ SLA tier
