# xl-s3

An S3 client on xl-fiber for the xlang programming language.

## Commits

- Never add `Co-Authored-By` trailers or any AI attribution to commits, pull requests, tags or release notes unless explicitly asked.
- Write short [Conventional Commits](https://www.conventionalcommits.org/) (`feat: ...`, `fix: ...`) that say what changed.
- release-please makes the releases from them; never edit `CHANGELOG.md` or `.release-please-manifest.json`, or push a version tag, by hand.

## Layout

- `src/sign.xl` signs, `src/xml.xl` reads the answers, `src/bucket.xl` holds the operations and the rules for repeating,
  `src/upload.xl` the uploads in parts.
- A rule for repeating needs a case in `test/faults.test.xl`, where the server plays a script.
- Import the modules of xl-fiber and xl-fetch directly (`.../xl-fiber/runtime`), not their index: generic closures through the index
  do not compile.

## Development

```sh
xl test          # inline tests and test/*.test.xl
test/run.sh      # what CI runs; see README.md for a run against a service
```
