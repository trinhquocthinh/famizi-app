#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
container_name=famizi-roles-test
container_started=false
failures=0

cleanup() {
  if [[ "$container_started" == true ]]; then
    docker rm -f "$container_name" >/dev/null
  fi
}
trap cleanup EXIT

postgres_password="$(openssl rand -hex 24)"
docker run --detach --name "$container_name" \
  --env "POSTGRES_PASSWORD=$postgres_password" postgres:16-alpine@sha256:38fc304aa5b136f221507ef048367b45c83eb46f171b72bb944de128966a79d6 >/dev/null
container_started=true
unset postgres_password

ready=false
for ((attempt = 0; attempt < 60; attempt++)); do
  if docker exec "$container_name" pg_isready -U postgres >/dev/null 2>&1; then
    ready=true
    break
  fi
  sleep 1
done
if [[ "$ready" != true ]]; then
  echo 'FAIL: PostgreSQL did not become ready' >&2
  docker logs "$container_name" >&2
  exit 1
fi

docker exec -i "$container_name" psql -X -U postgres -v ON_ERROR_STOP=1 <<'SQL'
CREATE ROLE famizi_test LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE DATABASE famizi_test OWNER famizi_test;
CREATE ROLE famizi_test_platform LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE ROLE famizi_test_reminders LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE ROLE famizi_test_money LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE ROLE famizi_test_jobs LOGIN NOSUPERUSER NOBYPASSRLS;
SQL

docker cp "$script_dir/roles.sql" "$container_name:/tmp/roles.sql"
for ((run = 1; run <= 2; run++)); do
  docker exec "$container_name" psql -X -U famizi_test -d famizi_test \
    -v ON_ERROR_STOP=1 -f /tmp/roles.sql
done

query() {
  local role="$1"
  local sql="$2"
  docker exec "$container_name" psql -X -U "$role" -d famizi_test \
    -v ON_ERROR_STOP=1 -At -c "$sql"
}

query famizi_test 'CREATE TABLE platform.t1(id int); CREATE TABLE reminders.t2(id int);'

report() {
  local result="$1"
  local label="$2"
  printf '%s: %s\n' "$result" "$label"
  if [[ "$result" == FAIL ]]; then
    failures=$((failures + 1))
  fi
}

expect_success() {
  local label="$1" role="$2" sql="$3" output
  if output="$(query "$role" "$sql" 2>&1)"; then
    report PASS "$label"
  else
    report FAIL "$label"
    printf '%s\n' "$output" >&2
  fi
}

expect_denied() {
  local label="$1" role="$2" sql="$3" output
  if output="$(query "$role" "$sql" 2>&1)"; then
    report FAIL "$label"
  elif [[ "$output" == *'permission denied'* ]]; then
    report PASS "$label"
  else
    report FAIL "$label"
    printf '%s\n' "$output" >&2
  fi
}

expect_success 'a) platform INSERT + SELECT platform.t1' famizi_test_platform \
  'INSERT INTO platform.t1 VALUES (1); SELECT * FROM platform.t1;'
expect_denied 'b) platform SELECT reminders.t2 denied' famizi_test_platform \
  'SELECT * FROM reminders.t2;'
expect_denied 'c) reminders SELECT platform.t1 denied' famizi_test_reminders \
  'SELECT * FROM platform.t1;'
expect_denied 'd) platform CREATE TABLE denied' famizi_test_platform \
  'CREATE TABLE platform.x(id int);'
expect_success 'e) jobs CREATE TABLE pgboss.job' famizi_test_jobs \
  'CREATE TABLE pgboss.job(id int);'

role_rows="$(query famizi_test "SELECT rolname, rolsuper, rolbypassrls FROM pg_roles WHERE rolname LIKE 'famizi_test%' ORDER BY rolname;")"
printf '%s\n' "$role_rows"
role_count=0
roles_safe=true
while IFS='|' read -r role super bypass; do
  role_count=$((role_count + 1))
  if [[ "$super" != f || "$bypass" != f ]]; then
    roles_safe=false
  fi
done <<< "$role_rows"
if [[ "$roles_safe" == true && "$role_count" == 5 ]]; then
  report PASS 'f) all five roles have rolsuper=f, rolbypassrls=f'
else
  report FAIL 'f) all five roles have rolsuper=f, rolbypassrls=f'
fi

docker exec -i "$container_name" psql -X -U postgres -v ON_ERROR_STOP=1 <<'SQL'
CREATE ROLE famizi_x LOGIN NOSUPERUSER NOBYPASSRLS;
CREATE DATABASE famizi_x OWNER famizi_x;
SQL
if output="$(docker exec "$container_name" psql -X -U famizi_x -d famizi_x \
  -v ON_ERROR_STOP=1 -f /tmp/roles.sql 2>&1)"; then
  report FAIL 'g) missing module role raises clear exception'
elif [[ "$output" == *'ERROR:  Missing module role: famizi_x_platform. Provision infrastructure roles before running roles.sql.'* ]]; then
  report PASS 'g) missing module role raises clear exception'
else
  report FAIL 'g) missing module role raises clear exception'
  printf '%s\n' "$output" >&2
fi

if ((failures > 0)); then
  exit 1
fi
