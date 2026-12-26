# xl-s3

An S3 client on xl-fiber for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Layout

Dependencies only go down this list; `src/index.xl` is the facade.

- `src/bucket.xl` the operations, `src/upload.xl` uploads in parts, `src/reader.xl` bodies read piece by piece.
- `src/send.xl` one request: signing, the connection, the attempts.
- `src/transport/` a socket as the byte stream of xl-http (`stream.xl`) and the pool of connections (`pool.xl`).
- Pure rules: `src/auth/sigv4.xl`, `src/address.xl`, `src/retry.xl`, `src/checksum.xl`, `src/xml.xl`, `src/config.xl`, `src/error.xl`.
- A rule for repeating needs a case in `test/faults.test.xl`, where the server plays a script (`test/fake.xl`).
- A defence needs a test and a row in `docs/security.md`.
- Import the modules of xl-fiber directly (`.../xl-fiber/runtime`), not its index: generic closures through the index do not
  compile.
- Helpers of inline tests do not stand under `#if test`: the test build of `test/*.test.xl` compiles the `@test` functions
  without them.
- Nothing from `std/http`, `std/tls`, `std/cloud` or `std/auth/sigv4`; from std only the percent-encoding and the hashes.

## Development

```sh
xl test          # inline tests and test/*.test.xl
test/run.sh      # what CI runs; see README.md for a run against a service
```
