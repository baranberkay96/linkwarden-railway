# Notice

This repository is a Railway template package for Linkwarden. It contains a Dockerfile, a start script and a small helper written for this template (MIT-licensed); it does not contain Linkwarden source code.

| Component | License | Used as |
|---|---|---|
| Linkwarden 2.17.0 | AGPL-3.0 | Official image `ghcr.io/linkwarden/linkwarden:v2.17.0@sha256:7c11fde5…`, extended with our start script |
| Meilisearch 1.13.3 | MIT (community edition) | Official image `getmeili/meilisearch:v1.13.3`, unmodified |
| PostgreSQL 18 | PostgreSQL License | `ghcr.io/railwayapp-templates/postgres-ssl:18.6` (Railway) |

## Our own code

- `services/linkwarden/railway-start.sh`: runs the migrations, and on an empty database starts the web app on 127.0.0.1 with registration open only there, creates the admin through `POST /api/v1/users`, stops it, then starts the web app and worker like the upstream image.
- `services/linkwarden/railway-count-users.ts`: counts users with Linkwarden's own Prisma client.

## Upstream files checked (tag v2.17.0)

- `Dockerfile`, `docker-compose.yml`, `.env.sample`, `apps/web/lib/api/controllers/users/postUser.ts`, `apps/web/pages/api/v1/users/index.ts`, `packages/filesystem/s3Client.ts`, `packages/prisma/index.ts`

Linkwarden is a trademark of its owners. This community template is not affiliated with or endorsed by Linkwarden.
