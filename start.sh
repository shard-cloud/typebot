#!/bin/bash
set -e

ROOT=/app/typebot # filled by install.sh, replaced on an update
DATA=/app/data

export DATABASE_URL="$DATABASE"
export NODE_ENV=production

# Encrypts the credentials saved in the database: it has to stay the same.
if [ -z "$ENCRYPTION_SECRET" ]; then
  mkdir -p "$DATA"
  [ -s "$DATA/encryption_secret" ] || (umask 077; openssl rand -hex 16 > "$DATA/encryption_secret")
  ENCRYPTION_SECRET=$(cat "$DATA/encryption_secret")
fi
export ENCRYPTION_SECRET

# Where published bots are served. With no domain of its own it is the builder's,
# and router.js tells them apart by path.
export NEXT_PUBLIC_VIEWER_URL="${NEXT_PUBLIC_VIEWER_URL:-$NEXTAUTH_URL}"

# Typebot compares it, letter by letter, with the address in lower case.
ADMIN_EMAIL="${ADMIN_EMAIL// /}"
export ADMIN_EMAIL="${ADMIN_EMAIL,,}"

# Only ADMIN_EMAIL and the people it invites can sign in. The page is public, and
# whoever has an account can publish bots with their own scripts on this domain.
export DISABLE_SIGNUP="${DISABLE_SIGNUP:-true}"
export DEFAULT_WORKSPACE_PLAN="${DEFAULT_WORKSPACE_PLAN:-UNLIMITED}"

# Typebot has no passwords: it emails a login code. Until an SMTP server is set,
# mail-to-logs.js receives the message and prints the code in the app's logs.
if [ -z "$SMTP_HOST" ]; then
  export SMTP_HOST=127.0.0.1 SMTP_PORT=2525
  export NEXT_PUBLIC_SMTP_FROM="${NEXT_PUBLIC_SMTP_FROM:-Typebot <typebot@localhost>}"
  node /app/mail-to-logs.js &
fi

until psql "$DATABASE" -c 'select 1' > /dev/null 2> /tmp/db-error; do
  echo "Waiting for the database: $(head -n 1 /tmp/db-error)"
  sleep 3
done

# Sign-in rate limits and WhatsApp media: nothing that has to survive a restart.
export REDIS_URL="${REDIS_URL:-redis://127.0.0.1:6379}"
"$ROOT/redis-server" --bind 127.0.0.1 --port 6379 --dir /tmp --save "" --loglevel warning &

# The official entrypoints. The builder's also runs the database migrations.
(cd "$ROOT/builder" && HOSTNAME=127.0.0.1 PORT=3001 exec bash builder-entrypoint.sh) &
(cd "$ROOT/viewer" && HOSTNAME=127.0.0.1 PORT=3002 exec bash viewer-entrypoint.sh) &

# Only 0.0.0.0:80 is routed to the app.
node /app/router.js &

# Any of them ending takes the container down, and the platform restarts it.
wait -n
echo "One of Typebot's processes stopped; restarting." >&2
exit 1
