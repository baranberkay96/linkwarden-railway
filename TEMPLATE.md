# Linkwarden 2.17 Bookmark Archiver (Postgres, Meilisearch): composer spec

## Listing

| Field | Value |
|---|---|
| Name | **Linkwarden 2.17 Bookmark Archiver (Postgres, Meilisearch)** |
| Description | Collaborative bookmarks with page archives; admin preset, files in Bucket. (74 chars) |
| Category | Other |
| Icon | `https://cdn.jsdelivr.net/gh/homarr-labs/dashboard-icons/png/linkwarden.png` |
| Repo | `baranberkay96/linkwarden-railway`, root `/services/linkwarden` |

## Base market templates (checked 2026-11-30)

| Code | Active | Notes |
|---|---|---|
| `CjEpfR` | 14 | `linkwarden:latest`, Postgres 16, registration flag only (first visitor becomes admin) |
| `linkwarden` | 4 | `latest`, Meilisearch 1.12.8, local storage |
| `linkwarden-railway` | 0 | third-party repo, split worker, mailpit |

## Services

| Service | Source | Port | Healthcheck | Volume |
|---|---|---|---|---|
| Linkwarden | repo `/services/linkwarden` (`FROM ghcr.io/linkwarden/linkwarden:v2.17.0@sha256:7c11fde5…`, 0.57 GB compressed) | 3000 public | `/api/v1/logins` (900 s) | — |
| Meilisearch | `getmeili/meilisearch:v1.13.3@sha256:bed3fb65…` | 7700 private | `/health` | `/meili_data` |
| Postgres | `postgres-ssl:18.6@sha256:f21aa09e…` | 5432 private | — | `/var/lib/postgresql/data` |
| Bucket | Railway Bucket (SPACES_* variables) | — | — | — |

## Design

1. **Admin before serving (8.37/8.41).** With no users, the web app runs on 127.0.0.1:3999 with registration enabled for that process only; the admin (user id 1) is created through `POST /api/v1/users`; then web + worker start with registration closed.
2. **Migrations retried** for 200 s while Postgres starts; failures exit before the public port opens.
3. **Deploy-form values (8.29):** invalid user name → `admin`; password < 8 → random (logged).
4. Archives in a private Bucket (`SPACES_*`, virtual-hosted style); Meilisearch on `[::]` for the private network.

## Improvements over market templates

- No first-visitor admin, digest pins, healthchecks, Meilisearch search, Bucket storage, worker concurrency limit.

## Verification checklist

- [ ] All SUCCESS; log "Admin 'admin' created".
- [ ] Stranger sign-up refused; admin login works; add a link; archive (screenshot/PDF) lands in the Bucket; search finds it.
- [ ] Short password redeploy: SUCCESS, old password still works.

## Open questions

- AI tagging untested (needs a provider key).
