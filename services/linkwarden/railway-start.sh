#!/bin/bash
# railway-start: Linkwarden with its admin created before the public port opens.
#
# Linkwarden's admin is the user with id NEXT_PUBLIC_ADMIN (1): whoever signs
# up first. This template keeps registration closed and, while the database
# has no users, starts the web app on 127.0.0.1 with registration open only
# there, creates the admin through Linkwarden's own sign-up API, stops it, and
# then starts the web app and the worker on PORT.
#
# Deploy-form values never fail the deploy: an invalid user name becomes
# "admin"; a password shorter than 8 characters creates the admin with a
# random password nobody knows (logged). A database that is not reachable
# yet makes the container exit so Railway restarts it.
set -Euo pipefail
export PATH="/data/node_modules/.bin:${PATH}"
readonly SETUP_PORT=3999
readonly BASE="http://127.0.0.1:${SETUP_PORT}"

log() { printf '[railway-start] %s\n' "$*" >&2; }
fail() { log "ERROR: $*"; log "Exiting so Railway restarts the service; the public port was never opened."; sleep 5; exit 1; }
random() { head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n'; }

PORT="${PORT:-3000}"
if [[ ! "$PORT" =~ ^[1-9][0-9]{0,4}$ ]] || (( PORT > 65535 )) || (( PORT == SETUP_PORT )); then
  log "WARNING: PORT '${PORT}' is not usable. Using 3000."
  PORT=3000
fi
[[ -n "${NEXTAUTH_SECRET:-}" ]] || fail "NEXTAUTH_SECRET is empty."

# Migrations (Postgres starts in parallel on the first deploy).
migrated=0
for (( i = 1; i <= 20; i++ )); do
  if prisma migrate deploy --schema=/data/packages/prisma/schema.prisma; then migrated=1; break; fi
  log "Database not ready (attempt ${i}/20); retrying in 10 s."
  sleep 10
done
(( migrated )) || fail "prisma migrate deploy failed."

users="$(cd /data/apps/worker && tsx railway-count-users.ts 2> /dev/null | sed -n 's/^USERS=//p')"
[[ "$users" =~ ^[0-9]+$ ]] || fail "could not count users."

if (( users == 0 )); then
  user="${LINKWARDEN_ADMIN_USERNAME:-admin}"
  user="$(printf '%s' "$user" | tr '[:upper:]' '[:lower:]')"
  if [[ ! "$user" =~ ^[a-z0-9_-]{3,50}$ ]]; then
    log "WARNING: LINKWARDEN_ADMIN_USERNAME must be 3-50 characters a-z, 0-9, _ or - (got '${LINKWARDEN_ADMIN_USERNAME:-}'). Using 'admin'."
    user=admin
  fi
  name="$(printf '%s' "${LINKWARDEN_ADMIN_NAME:-Admin}" | tr -d '"\\\r\n' | cut -c1-50)"
  [[ -n "$name" ]] || name=Admin
  password="${LINKWARDEN_ADMIN_PASSWORD:-}"
  if (( ${#password} < 8 )) || [[ "$password" == *$'\n'* ]]; then
    log "WARNING: LINKWARDEN_ADMIN_PASSWORD is empty, multi-line or shorter than 8 characters. The admin gets a random password nobody knows; delete the Postgres volume and redeploy with a valid password, or reset it in the database."
    password="$(random)"
  fi

  log "Empty database: creating the admin '${user}' on a private port."
  (cd /data/apps/web && NEXT_PUBLIC_DISABLE_REGISTRATION=false exec next start -H 127.0.0.1 -p "$SETUP_PORT") > /tmp/railway-setup.log 2>&1 &
  pid=$!
  for (( i = 0; i < 120; i++ )); do
    curl -fsS --max-time 3 -o /dev/null "${BASE}/api/v1/logins" 2> /dev/null && break
    kill -0 "$pid" 2> /dev/null || { cat /tmp/railway-setup.log >&2; fail "the private web app exited."; }
    sleep 1
  done
  body="$(PW="$password" U="$user" N="$name" node -e 'process.stdout.write(JSON.stringify({name:process.env.N,username:process.env.U,password:process.env.PW}))')"
  code="$(printf '%s' "$body" | curl -s -o /tmp/railway-signup.json -w '%{http_code}' --max-time 60 \
    -H 'Content-Type: application/json' --data-binary @- "${BASE}/api/v1/users" || true)"
  pkill -TERM -f "next start -H 127.0.0.1 -p ${SETUP_PORT}" 2> /dev/null || true
  kill "$pid" 2> /dev/null || true
  wait "$pid" 2> /dev/null || true
  unset password body
  if [[ "$code" != "201" && "$code" != "200" ]]; then
    log "Sign-up answered HTTP ${code}: $(head -c 300 /tmp/railway-signup.json 2> /dev/null)"
    fail "creating the admin failed."
  fi
  log "Admin '${user}' created."
else
  log "${users} user(s) exist; LINKWARDEN_ADMIN_* are not used."
fi
rm -f /tmp/railway-signup.json /tmp/railway-setup.log
unset LINKWARDEN_ADMIN_PASSWORD

export NEXT_PUBLIC_DISABLE_REGISTRATION="${NEXT_PUBLIC_DISABLE_REGISTRATION:-true}"
log "Starting the web app on port ${PORT} and the worker."
exec concurrently -k -n web,worker \
  "cd /data/apps/web && exec next start -p ${PORT}" \
  "cd /data/apps/worker && exec tsx worker.ts"
