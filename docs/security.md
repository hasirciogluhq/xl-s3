# Security

What a hostile value from the caller, or a hostile server or network, could try, what stops it, and the test that shows it. Only what a
test proves is listed. Test names are in `test/*.test.xl`, or beside the code in `src`.

| Attack | Defence | Test |
|---|---|---|
| A key with `?`, `#`, `&` or line breaks turns into a query, a header or a second request ([CVE-2026-144516](https://vuldb.com/vuln/452474)) | Keys are percent-encoded | `keeps a key in the path`, `aKeyCannotBecomeAQueryOrAHeader` |
| An empty key or a `..` segment addresses the bucket or another object | Such keys are refused before anything is sent | `refuses keys that address something else`, `dotSegmentsAndEmptyKeysAreRefused` |
| A key with a leading slash is written as another object than it is read or removed ([CVE-2026-144515](https://vulnpocalypse.ch/cve/CVE-2026-144515)) | One encoding for every operation; the slash stays | `keeps a key in the path` |
| A bucket name or region changes the host that is asked ([GHSA-j965-2qgj-vjmq](https://cvereports.com/reports/GHSA-J965-2QGJ-VJMQ), [GHSA-6475-r3vj-m8vf](https://advisories.gitlab.com/pkg/npm/@smithy/config-resolver/GHSA-6475-r3vj-m8vf/)) | Both must be plain names; an endpoint with a path is refused | `aNameThatChangesTheHostIsRefused`, `passes on no hostile region` |
| A line break in a content type, etag, access key or token adds a header | xl-http refuses it; the failure does not show the value | `refuses line breaks in header values` |
| A redirect sends the signed headers to another host ([CVE-2018-1000007](https://curl.se/docs/CVE-2018-1000007.html), [CVE-2022-27776](https://curl.se/docs/CVE-2022-27776.html)) | No redirect is followed; it is reported as `Redirect` with the region | `does not follow a redirect` |
| A fake server takes the requests | TLS certificates are always checked; there is no switch for it | `refuses an untrusted certificate` |
| A cut connection passes a short object off as whole | A body must reach its length or last chunk; over TLS the closing message is needed; over TCP a body without a length is refused | `takes no body that was cut off` (TCP and TLS), `takes no body without a length over TCP` |
| Bytes that nobody asked for are taken as the next answer | Such a connection is not used again | `drops a connection that sent something unasked`, `closes a body that was not read` |
| A body is changed on the way over plain HTTP | Bodies are signed there, whatever `unsignedPayload` says | `signs bodies over plain HTTP`, `leaves a body unsigned only when asked` |
| Content arrives other than it was stored | `get` and `read` check the checksum that the service holds for a whole object | `checks the checksum of an object` |
| XML entities that expand to gigabytes | Only the five named and the numeric entities exist | `expands no entities`, `declaredEntitiesDoNotExpand` |
| XML that takes quadratic time to read | An entity is looked for in a few bytes only | `aRowOfAmpersandsIsReadOnce` |
| Endless or huge answers | Limits on listings, errors and whole objects, checked against the announced length first | `takes no oversized answer` |
| A listing that never ends | It must move on | `ends a listing that repeats itself` |
| Secrets in error texts and logs | No failure holds a key, a token or a signature; of the server's error only a short code word is passed on | `shows no secret in a failure`, `onlyAShortWordIsAnErrorCode` |
| A presigned URL gives away the secret, or stays valid for ever | It carries a signature only, for at most 7 days | `presigns without giving away the secret` |

## Limits of these defences

- Over plain `http://` anybody on the way can read the requests and the content, and change answers. Use it only on a network you trust.
- A presigned URL is a password for one object until it expires.
- Ranges (`getRange`, `readRange`) and objects uploaded in parts have no checksum of the content that the client could compare.
- With `unsignedPayload`, only TLS protects an uploaded body.
- The keys stay in memory as long as the bucket lives, and are not wiped.
- A server that answers very slowly, one byte at a time, is bounded only by `totalMs`, and by the caller for a body that is read piece by piece.
