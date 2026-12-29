# Changelog

## [0.2.3](https://github.com/hasirciogluhq/xl-s3/compare/v0.2.2...v0.2.3) (2026-12-29)


### Bug Fixes

* name the package by its address ([8030b6d](https://github.com/hasirciogluhq/xl-s3/commit/8030b6d9eacf062e5cf27b61c93cd3784132b345))

## [0.2.2](https://github.com/hasirciogluhq/xl-s3/compare/v0.2.1...v0.2.2) (2026-12-29)


### Bug Fixes

* **ci:** publish release tags to the package index ([5b82e1d](https://github.com/hasirciogluhq/xl-s3/commit/5b82e1d5207ccdcd7c3cc950f1700d432d561360))

## [0.2.1](https://github.com/hasirciogluhq/xl-s3/compare/v0.2.0...v0.2.1) (2026-12-29)


### Bug Fixes

* use xl-fiber v0.8.1 and xl-http v0.6.1 ([#4](https://github.com/hasirciogluhq/xl-s3/issues/4)) ([239c83a](https://github.com/hasirciogluhq/xl-s3/commit/239c83aee29fb178676aef8fc2fc4aa49333c557))

## [0.2.0](https://github.com/hasirciogluhq/xl-s3/compare/v0.1.0...v0.2.0) (2026-12-26)


### ⚠ BREAKING CHANGES

* a bucket is opened with Bucket.open and an S3Config; xl-fetch and std's HTTP types are gone, so Bucket.client is gone and S3Error has new variants.

### Features

* build the client on xl-fiber and xl-http alone ([15f7992](https://github.com/hasirciogluhq/xl-s3/commit/15f7992060a1a3be9d2f9e51b208231dbf874356))


### Bug Fixes

* use xl-http v0.4.0 and send a content type in the presigned PUT test ([98e65e5](https://github.com/hasirciogluhq/xl-s3/commit/98e65e5ab02e3780cbeb3e9f45cc6eb50afd4c9f))

## 0.1.0 (2026-12-26)


### Features

* a client for one bucket with ranged reads, conditional writes, retries and multipart uploads ([#1](https://github.com/hasirciogluhq/xl-s3/issues/1)) ([e12a3de](https://github.com/hasirciogluhq/xl-s3/commit/e12a3de730a98f60d5ceb4602a296e1d61605d13))
