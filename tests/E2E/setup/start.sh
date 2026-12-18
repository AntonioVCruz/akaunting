#!/usr/bin/env bash
set -euo pipefail
umask 077

if [[ -e .env || -e database/e2e.sqlite ]]; then
  echo 'The browser fixture requires a fresh checkout.' >&2
  exit 1
fi

app_key=${AKAUNTING_API_KEY:?Set AKAUNTING_API_KEY for the disposable fixture}
unset AKAUNTING_API_KEY
cp serviceworker.js manifest.json public/
touch database/e2e.sqlite
sed -e 's/^APP_ENV=.*/APP_ENV=local/' \
    -e 's/^APP_DEBUG=.*/APP_DEBUG=false/' \
    -e "s|^APP_URL=.*|APP_URL=$FIXTURE_URL|" \
    -e 's/^DB_CONNECTION=.*/DB_CONNECTION=sqlite/' \
    -e "s|^DB_DATABASE=.*|DB_DATABASE=\"$PWD/database/e2e.sqlite\"|" \
    -e 's/^DB_PREFIX=.*/DB_PREFIX=e2e_/' \
    -e 's/^MAIL_MAILER=.*/MAIL_MAILER=log/' .env.example > .env
php artisan package:discover --ansi
php artisan key:generate --force
php tests/E2E/setup/install.php "$RUNNER_TEMP/akaunting-e2e-variables.json"
printf '%s\n' "$app_key" | php tests/E2E/setup/configure-key.php
unset app_key

php artisan serve --host=127.0.0.1 --port="${FIXTURE_URL##*:}" > "$RUNNER_TEMP/akaunting-e2e-server.log" 2>&1 &
for attempt in {1..30}; do
  if curl --silent --fail --max-time 2 "$FIXTURE_URL/auth/login" | grep -F 'name="email"' > /dev/null; then
    exit 0
  fi
  sleep 1
done
echo 'The Akaunting login form did not become ready.' >&2
exit 1
