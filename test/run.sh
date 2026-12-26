#!/usr/bin/env bash
# What CI runs: the tests at -O0, -O2 and -O3, one file at a time because they measure time, a program that depends on the package
# (test/consumer), test/live.xl at the three levels and a build of the benchmark. With MOTO, the path of a moto_server
# (https://github.com/getmoto/moto), test/live.xl runs against it; with S3_ENDPOINT, against the service of the environment.
set -u
cd "$(dirname "$0")/.."
work=$(mktemp -d)
server=
trap '[ -n "$server" ] && kill "$server"; rm -rf "$work"' EXIT
fail=0

xl pkg install || exit 1
for opt in -O0 -O2 -O3; do
  echo "== xl test $opt"
  timeout 600 xl test -j 1 "$opt" || fail=1
done

src=$PWD/src
if command -v cygpath >/dev/null; then src=$(cygpath -m "$src"); fi
(cd test/consumer && xl pkg install) || exit 1
for opt in -O0 -O2 -O3; do
  echo "== test/consumer $opt"
  (cd test/consumer && xl build main.xl "$opt" -M "github.com/hasirciogluhq/xl-s3=$src" -o "$work/consumer.exe") \
    && timeout 60 "$work/consumer.exe" >"$work/consumer.log" \
    && grep -q "^put: no answer: could not connect" "$work/consumer.log" \
    && grep -q "^presigned: http://127.0.0.1:9/box/k?X-Amz-Algorithm=" "$work/consumer.log" \
    || { echo "FAIL test/consumer $opt"; fail=1; }
done

echo "== bench/throughput.xl"
xl build bench/throughput.xl -O3 -o "$work/bench.exe" || fail=1

if [ -n "${MOTO:-}" ]; then
  "$MOTO" -p 5555 >"$work/moto.log" 2>&1 &
  server=$!
  export S3_ENDPOINT=http://127.0.0.1:5555 S3_REGION=us-east-1 S3_BUCKET=box S3_ACCESS_KEY_ID=a S3_SECRET_ACCESS_KEY=b S3_PATH_STYLE=1
  curl -s --noproxy '*' --retry 30 --retry-delay 1 --retry-connrefused -X PUT "$S3_ENDPOINT/$S3_BUCKET" -o /dev/null || exit 1
fi
for opt in -O0 -O2 -O3; do
  echo "== test/live.xl $opt"
  xl build test/live.xl "$opt" -o "$work/live.exe" || exit 1
  if [ -n "${S3_ENDPOINT:-}" ]; then timeout 300 "$work/live.exe" || fail=1; else echo "built only: no S3 service"; fi
done
exit $fail
