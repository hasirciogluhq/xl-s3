# xl-s3

An S3 client for [xlang](https://github.com/hasirciogluhq/xlang) on [xl-fiber](https://github.com/hasirciogluhq/xl-fiber) and
[xl-http](https://github.com/hasirciogluhq/xl-http): streaming, ranged reads, conditional writes, retries, multipart uploads and
presigned URLs. It works with Amazon S3 and with services that speak the same protocol, such as MinIO and R2.

A request suspends only its fiber. Connections are kept open and used again.

## Install

```bash
xl pkg add github.com/hasirciogluhq/xl-s3
xl pkg install
```

## Usage

```xlang
from "github.com/hasirciogluhq/xl-fiber/runtime" import FiberContext
from "github.com/hasirciogluhq/xl-s3" import Bucket, s3Config, Credentials, describe

local ctx = FiberContext()
ctx.spawn(|| {
    local config = s3Config(String("https://s3.eu-central-1.amazonaws.com"), String("eu-central-1"), String("my-bucket"))
    local keys = Credentials(String("access key"), String("secret key"))
    local bucket = Bucket.open(&ctx, config, keys).unwrap()

    bucket.put(&String("logs/1"), &String("hello")).unwrap()
    println("{}", bucket.getRange(&String("logs/1"), 1, 3).unwrap())       // ell

    local r = bucket.putIfAbsent(&String("commits/7"), &String("mine"))
    if r.isErr() { println("{}", describe(&r.unwrapErr())) }               // somebody else was first
})
ctx.run()
```

A bucket belongs to the thread of its `FiberContext`; any number of fibers may use it at once. Every operation returns a
`Result` with an `S3Error`.

| Operation | |
|---|---|
| `put(&key, &body)`, `put(&key, &body, contentType)` | writes an object and gives its etag |
| `putIfAbsent(&key, &body)` | the same, but fails with `Precondition` when the key exists |
| `putIfMatch(&key, &body, &etag)` | the same, but fails with `Precondition` when the object has another etag |
| `get(&key)`, `getRange(&key, offset, n)` | the content, or a part of it; a range behind the end is empty |
| `read(&key)`, `readRange(&key, offset, n)` | an `ObjectReader` with `read(&out, max)`, which gives 0 at the end |
| `head(&key)` | an `ObjectInfo` with `key`, `size` and `etag` |
| `delete(&key)` | a missing object is no failure |
| `copy(&from, &to)` | copies an object of at most 5 GiB inside the bucket |
| `list(&prefix)`, `listPage(&prefix, &after, limit)` | all objects in the order of their keys, or some of them |
| `presignGet(&key, seconds)`, `presignPut(&key, seconds)` | a URL that works without the keys, for at most 7 days |
| `openWriter(&bucket, &key)` | an `ObjectWriter` with `write(data)`, `finish()` and `abort()` |
| `startUpload(&bucket, &key)` | an `Upload` with `add(&part)`, `finish()` and `abort()` |

## Large objects

```xlang
local writer = openWriter(&bucket, &String("big")).unwrap()
writer.write("first piece").unwrap()
writer.finish().unwrap()            // one put, or a multipart upload once there is more than one part

local reader = bucket.read(&String("big")).unwrap()
local piece = String()
while reader.read(&piece, 65536).unwrap() > 0 {
    // use `piece`
    piece.clear()
}
```

A writer holds one part (`partSize`, 8 MiB) in memory and allows 10000 of them. A reader holds what you ask for.

## Settings

`s3Config` fills an `S3Config` with these defaults; change its fields before `Bucket.open`.

| Field | Default | |
|---|---|---|
| `pathStyle` | `false` | the bucket behind the host, as MinIO and other local services want it |
| `attempts`, `delayMs`, `maxDelayMs` | 5, 100, 5000 | retries, with a random wait that doubles |
| `maxRetryAfterMs` | 60000 | the most that a `Retry-After` of the server is followed |
| `connectMs`, `readMs`, `totalMs` | 10000, 30000, 300000 | to connect, for each wait, for a request with its retries; 0 is no limit |
| `maxObject` | 256 MiB | the largest answer of `get` and `getRange` |
| `partSize` | 8 MiB | the parts of an `ObjectWriter` |
| `maxIdle`, `idleMs` | 16, 15000 | idle connections that are kept, and for how long |
| `unsignedPayload` | `false` | over https, do not hash bodies: faster uploads, protected by TLS alone |

For R2 use `https://<account>.r2.cloudflarestorage.com` as the endpoint and `auto` as the region. For a local MinIO use
`http://127.0.0.1:9000` with `pathStyle = true`.

## Behaviour

- **Retries.** A request is made again when no answer comes or the service answers 408, 429, 500, 502, 503, 504, `SlowDown`,
  `RequestTimeout` or a write conflict, and when a 200 to a copy or to the end of an upload holds such an error. Starting an upload is
  only tried again when the service says it did nothing.
- **Lost answers.** A conditional write can be done although its answer never came, and the next attempt is then refused. The client
  reads the object in this case: if it holds the same content, the write counts as done. Writers that must be told apart put something
  of their own into the content.
- **Redirects** are not followed. A bucket in another region gives `Redirect` with the name of the region.
- **Signing.** Signature Version 4 in the `Authorization` header. Bodies are signed with their SHA-256; `aws-chunked` streaming
  signatures are not used, as every body and part is in memory when it is sent. Presigned URLs carry `UNSIGNED-PAYLOAD`.
- **Checksums.** `get` and `read` check the checksum that the service holds for a whole object.
- **Content encoding.** An object stored with `Content-Encoding: gzip` comes as it is stored. No `Accept-Encoding` is sent and
  nothing is decoded, as checksums and ranges are of the stored bytes.
- **Reading piece by piece.** `totalMs` holds until the answer starts; after that each wait has `readMs`.
- **Keys** that are empty or have a `.` or `..` segment are refused.
- **Conditions depend on the service.** Before you rely on `putIfAbsent`, run `test/live.xl` against yours. SeaweedFS 3.97 lets several
  writers that come at the same moment all succeed.
- **Unfinished uploads** stay in the bucket and cost money. Give the bucket a lifecycle rule that removes them.

[docs/security.md](docs/security.md) lists the attacks that are tested, and what is not covered.

## Not built

- Metadata of objects, versions, delimiters in listings, copies between buckets.
- Credentials from instance roles or configuration files.
- HTTP/2, proxies.

## Development

```bash
xl test                                  # inline tests, and test/*.test.xl against scripted servers (needs sh and openssl)
MOTO=<path of moto_server> test/run.sh   # what CI runs: test/live.xl against a local S3 service too
S3_ENDPOINT=... S3_REGION=... S3_BUCKET=... S3_ACCESS_KEY_ID=... S3_SECRET_ACCESS_KEY=... xl run test/live.xl
```

The last line tests a real bucket, under a prefix that it removes at the end. `S3_PATH_STYLE=1` selects the path style.
`bench/throughput.xl` measures uploads and downloads with the same environment.

Releases are made by [release-please](https://github.com/googleapis/release-please) from
[Conventional Commits](https://www.conventionalcommits.org/) on `main`.

## License

Apache 2.0
