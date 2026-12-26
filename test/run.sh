#!/usr/bin/env bash
# The tests at -O0 and -O2, one file at a time because they measure time. With MOTO, the path of a moto_server
# (https://github.com/getmoto/moto), test/live.xl runs against it; with S3_ENDPOINT, against the service of the environment.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
server=
trap '[ -n "$server" ] && kill "$server"; rm -rf "$work"' EXIT
fail=0

xl pkg install || exit 1
for opt in -O0 -O2; do
  echo "== xl test $opt"
  timeout 300 xl test -j 1 "$opt" || fail=1
done

echo "== test/live.xl"
xl build test/live.xl -O2 -o "$work/live.exe" || exit 1
if [ -n "${MOTO:-}" ]; then
  "$MOTO" -p 5555 >"$work/moto.log" 2>&1 &
  server=$!
  export S3_ENDPOINT=http://127.0.0.1:5555 S3_REGION=us-east-1 S3_BUCKET=box S3_ACCESS_KEY_ID=a S3_SECRET_ACCESS_KEY=b S3_PATH_STYLE=1
  curl -s --noproxy '*' --retry 30 --retry-delay 1 --retry-connrefused -X PUT "$S3_ENDPOINT/$S3_BUCKET" -o /dev/null || exit 1
fi
if [ -n "${S3_ENDPOINT:-}" ]; then timeout 120 "$work/live.exe" || fail=1; else echo "built only: no S3 service"; fi
exit $fail
