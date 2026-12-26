# xl-s3

An S3 client for [xl-fiber](https://github.com/hasirciogluhq/xl-fiber): ranged reads, conditional writes, retries and multipart
uploads, for [xlang](https://github.com/hasirciogluhq/xlang).

It is made for programs that keep their data in a bucket. Compared with `std/cloud` it suspends only the fiber, keeps connections
open, tries again when the service is busy, and can create an object that must not exist yet.

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-s3
xl pkg install
```

## Usage

```xlang
from "github.com/hasirciogluhq/xl-fiber/runtime" import FiberContext
from "github.com/hasirciogluhq/xl-s3" import Bucket, Credentials, S3Error, describe

local ctx = FiberContext()
local keys = Credentials(String("access key"), String("secret key"))
local endpoint = String("https://s3.eu-central-1.amazonaws.com")
local bucket = Bucket(&ctx, &endpoint, String("eu-central-1"), &String("my-bucket"), keys, false)
ctx.spawn(|| {
    bucket.put(&String("logs/1"), &String("hello")).unwrap()
    println("{}", bucket.getRange(&String("logs/1"), 1, 3).unwrap())       // ell

    local r = bucket.putIfAbsent(&String("commits/7"), &String("mine"))
    if r.isErr() { println("{}", describe(&r.unwrapErr())) }               // somebody else was first
})
ctx.run()
```

The last argument of `Bucket` is the path style: `true` puts the bucket behind the host, as MinIO and other local services want it.

| Method | |
|---|---|
| `put(&key, &body)` | writes an object and gives its etag |
| `putIfAbsent(&key, &body)` | the same, but fails with `Precondition` when the key exists |
| `putIfMatch(&key, &body, &etag)` | the same, but fails with `Precondition` when the object has another etag |
| `get(&key)`, `getRange(&key, offset, n)` | the content, or a part of it; a range behind the end is empty |
| `head(&key)` | an `ObjectInfo` with `key`, `size` and `etag` |
| `delete(&key)` | a missing object is no failure |
| `list(&prefix)`, `listPage(&prefix, &after, limit)` | all objects in the order of their keys, or some of them |
| `startUpload(&bucket, &key)` | an `Upload` with `add(&part)`, `finish()` and `abort()` |

- **Retries.** An operation makes up to `attempts` requests (5) when no answer comes or the service answers 408, 429, 500, 502, 503,
  504 or a write conflict. In between it waits a random time that grows from `delayMs` (100) to 5 seconds.
- **Lost answers.** A conditional write can be done although its answer never came, and the next attempt is then refused. The client
  reads the object in this case: if it holds the same content, the write counts as done. Writers that must be told apart put something
  of their own into the content.
- **Conditions depend on the service.** Before you rely on `putIfAbsent`, run `test/live.xl` against yours. SeaweedFS 3.97 lets several
  writers that come at the same moment all succeed.
- **Limits.** `bucket.client` is the [xl-fetch](https://github.com/hasirciogluhq/xl-fetch) client; its `timeoutMs` (30 seconds)
  holds for each attempt and its `maxBody` (256 MiB) for an answer.
- **Unfinished uploads** stay in the bucket and cost money. Give the bucket a lifecycle rule that removes them.

## Not built

- Content types and metadata of objects, versions, copies, delimiters in listings.
- Presigned URLs; `std/cloud` has them.
- Streaming bodies: an object, or a part of an upload, is in memory as a whole.
- Credentials from instance roles or configuration files.

## Development

```bash
xl test                              # inline tests, and the rules for repeating against a scripted server
MOTO=<path of moto_server> test/run.sh   # what CI runs: test/live.xl against a local S3 service too
S3_ENDPOINT=... S3_REGION=... S3_BUCKET=... S3_ACCESS_KEY_ID=... S3_SECRET_ACCESS_KEY=... xl run test/live.xl
```

The last line tests a real bucket, under a prefix that it removes at the end. `S3_PATH_STYLE=1` selects the path style.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`.

## License

Apache 2.0
