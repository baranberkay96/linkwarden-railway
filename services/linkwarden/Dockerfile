# syntax=docker/dockerfile:1
#
# Linkwarden v2.17.0 for Railway (official image, pinned by digest; web app,
# background worker, Chromium headless shell and monolith for archiving).
# To upgrade, replace tag and digest together and redeploy; migrations run
# on every start.
FROM ghcr.io/linkwarden/linkwarden:v2.17.0@sha256:7c11fde57d1a0c819b6de0079966eba3a33584d718464af7dacde22bd470ae46

COPY --chmod=0755 railway-start.sh /usr/local/bin/railway-start
COPY --chmod=0644 railway-count-users.ts /data/apps/worker/railway-count-users.ts

ENV PORT=3000
EXPOSE 3000
CMD ["/usr/local/bin/railway-start"]
