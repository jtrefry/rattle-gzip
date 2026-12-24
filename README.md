# rattle-gzip

gzip and raw DEFLATE compression for [Rattle](https://github.com/anthropics/rattle), written from RFC 1951 and RFC 1952. Public names follow the Rust [`flate2`](https://docs.rs/flate2) crate.

**Building an app?** This is one of the parts. Start with [Rattle Web](https://github.com/jtrefry/rattle-web) for websites and web apps, or [Rattle Tiny API](https://github.com/jtrefry/rattle-tiny-api) for JSON APIs: frameworks for building with AI, where the compiler checks the work.

Rattle web libraries use it to compress pages and static assets for `Content-Encoding: gzip`.

## Public API

- `compress(data, level)`: one gzip member, with no file name and a zero time stamp, so the same input always gives the same bytes
- `decompress(data, limit)`: one gzip member, checking its CRC-32 and length, and refusing to produce more than `limit` bytes
- `deflate(data, level)` and `inflate(data, limit)`: raw DEFLATE streams, with no wrapper
- `Deflater::new(level)`, then `message(data)` for each message: a raw DEFLATE stream where every message is compressed with help from the ones before it, for live updates
- `Compression::new(0..=9)`, `none`, `fast`, `best`, and `default` (6)
- `crc32(data)` and `Crc32` for streaming
- `Error`: `Truncated`, `Invalid`, `TooLarge`, or `Checksum`

```rust
let page = gzip::compress(html.as_bytes(), gzip::Compression::best());
let back = gzip::decompress(&page, 10 * 1024 * 1024)?;
```

## How it compresses

LZ77 with hash chains over a 32 KiB window, lazy matching from level 4 up, and zlib's rule that a 3-byte match from more than 4 KiB back is not worth sending. Each block of up to 32,768 tokens is written stored, with the fixed code, or with its own length-limited Huffman code, whichever is smallest.

Sizes from `scripts/crosscheck.sh`, raw DEFLATE at level 9, against Python 3.12's zlib:

| Input | Bytes | rattle-gzip | zlib |
|---|---:|---:|---:|
| HTML list | 307,780 | 25,476 | 25,448 |
| JSON array | 823,505 | 62,425 | 62,395 |
| Program binary | 2,000,000 | 994,755 | 994,194 |
| Random bytes | 300,000 | 300,050 | 300,095 |
| Zeros | 1,000,000 | 985 | 985 |

Use `Compression::best()` for assets compressed once at build or startup time, and a low level for responses compressed per request.

## Safety

- **Bounded output.** `decompress` and `inflate` fail with `TooLarge` before passing the limit, so a small input cannot expand without bound.
- **Strict decoding.** Over-full and incomplete Huffman codes are refused, except where RFC 1951 allows them. So are distances before the start of the output, bad stored lengths, reserved block types and gzip flags, a wrong CRC-32 or length, and data after the member.
- **Proved memory safe.** Rattle proves the crate memory safe. It does not prove the output correct. That rests on the tests below.
- **Not audited.** No outside party has reviewed this code.

## Tests

- Round trips at all ten levels over empty input, one to three bytes, zeros, repeats, text, random data at and past the 65,535-byte stored block size, and a mix
- Streams from zlib (dynamic and fixed blocks) and Python's `gzip`, including a file name in the header
- Sizes held within 1% of zlib level 9, and level 1 no larger than zlib's
- Truncation at every byte, and bit flips at every byte, never decoding to wrong data
- Streams of messages at all ten levels, past where the window slides
- Output limits, header and trailer checks, and RFC 1951's canonical code example

`scripts/crosscheck.sh` builds `gzip_cli` and checks it against Python's zlib in both directions at every level, over text, JSON, a program binary, random bytes, zeros, and empty input.

## Clone

Develop on x86-64 Linux. Sibling clones under one parent folder are the local Bazel layout:

```
git clone https://github.com/anthropics/rattle.git
git clone https://github.com/jtrefry/rattle-gzip.git
```

`MODULE.bazel` points `rattle` at `../rattle/rattle`.

## Build and test

```
bazel test //...
scripts/crosscheck.sh
```

## Use from another Bazel module

```
bazel_dep(name = "rattle_gzip")
local_path_override(
    module_name = "rattle_gzip",
    path = "../rattle-gzip",
)
```

Then depend on `@rattle_gzip//:gzip`.

## Publishing

Rattle has no official crate registry. Publish this library by tagging a GitHub release, such as `v0.1.0`. Consumers depend on that git revision with Bazel. Local builds use the sibling clone.

## License

MIT License. See [LICENSE](LICENSE).
