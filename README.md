# Deploy and Host Linkwarden with Railway

Linkwarden is an open-source, collaborative bookmark manager that saves a copy of every page you bookmark: a screenshot, a PDF, a single-file HTML archive and a readable text view, so links stay useful after the original disappears. This template runs Linkwarden 2.17 with PostgreSQL 18, Meilisearch for full-text search and a Railway Bucket for archives, with your admin account created on the first deploy.

## About Hosting Linkwarden

Linkwarden is a Next.js web app plus a background worker that opens each new link in a headless Chromium and stores the archives. It needs PostgreSQL for users, collections and links, optional Meilisearch for fast full-text search, and file storage for the archives. Here the files go to a private Railway Bucket through Linkwarden's S3 support, so the app service needs no volume.

The first account to sign up becomes the Linkwarden admin. This template keeps public registration closed and creates that admin from your variables on a private port before the public URL is served.

## Common Use Cases

- Personal read-later list with permanent page archives
- Shared team or research collections with permissions per collection
- Preserving references, documentation and articles against link rot
- Organising bookmarks with tags, collections and full-text search
- Importing bookmarks from browsers, Pocket or other managers

## Dependencies for Linkwarden Hosting

- Linkwarden 2.17.0 (official image, pinned by digest)
- PostgreSQL 18 (Railway's `postgres-ssl` image)
- Meilisearch 1.13.3 (the version upstream's compose file pins)
- A Railway Bucket for archives

### Deployment Dependencies

- Linkwarden: https://linkwarden.app/ and https://github.com/linkwarden/linkwarden
- Self-hosting docs: https://docs.linkwarden.app/self-hosting/installation
- Environment variables: https://docs.linkwarden.app/self-hosting/environment-variables

### Implementation Details

| Service | Purpose | Volume |
|---|---|---|
| Linkwarden | Web app and archive worker (headless Chromium), healthcheck `/api/v1/logins` | — |
| Meilisearch | Full-text search index (private network) | `/meili_data` |
| Postgres | Users, collections, links (private network) | `/var/lib/postgresql/data` |
| Bucket | Screenshots, PDFs, HTML archives | Railway Bucket |

**First login:** open the public URL and sign in with `LINKWARDEN_ADMIN_USERNAME` and `LINKWARDEN_ADMIN_PASSWORD` from the Linkwarden service's Variables tab. Change the password in Settings. The variables are only used while the database has no users; a password shorter than 8 characters creates the admin with a random one (see the deploy logs).

**More users:** the admin creates accounts under Settings > Admin. To allow public sign-up, set `NEXT_PUBLIC_DISABLE_REGISTRATION=false`.

**Browser extension and apps:** point the Linkwarden extension or mobile app at `https://{your-domain}`.

**AI tagging (optional):** set `OPENAI_API_KEY` and `OPENAI_MODEL` (or another provider's variables from the Linkwarden docs).

**Resources:** each archive job runs a headless Chromium; `MAX_WORKERS` (default 2) limits how many run at once. Idle memory is a few hundred MB; archiving bursts need more.

**Upgrades:** Linkwarden is pinned in `services/linkwarden/Dockerfile` (tag and digest). Replace both with a newer release and redeploy; migrations run on start.

### Why Deploy Linkwarden on Railway?

Railway runs the app, worker, search and database together with private networking and a managed Bucket, so archives and search work from the first minute. Your instance is closed to strangers from the start and grows with your collection.
