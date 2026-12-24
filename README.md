<p align="center">
  <img src="docs/brand/banner.jpg" width="100%" alt="rattle-gzip: Smaller files. Smaller messages. Cross-checked against zlib. The picture is of Frostbite, a white rattlesnake in the snow.">
</p>

<h1 align="center">rattle-gzip</h1>

<p align="center">
  <b>gzip and DEFLATE for <a href="https://github.com/anthropics/rattle">Rattle</a>, for files and for live messages.</b>
</p>

<p align="center">
  <a href="https://github.com/jtrefry/rattle-gzip/actions/workflows/test.yml"><img src="https://github.com/jtrefry/rattle-gzip/actions/workflows/test.yml/badge.svg?branch=main" alt="Tests"></a>
  <img src="https://img.shields.io/badge/never_panics-proved-12a071" alt="Never panics: proved">
  <img src="https://img.shields.io/badge/status-research_preview-orange" alt="Status: research preview">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="License: MIT"></a>
</p>

<p align="center">
  <a href="#an-example">Example</a> · <a href="#how-small">How small</a> · <a href="#reference">Reference</a> · <a href="#try-it">Try it</a>
</p>

Written from RFC 1951 and RFC 1952, and within 0.12% of zlib's size at its best level. It also packs a stream of messages, each with help from the ones before it: the live updates in [Rattle Trail](https://github.com/jtrefry/rattle-trail) shrink to about 3.5% of their size.

**Building an app?** Start one level up, where more is done for you: [rattle-web](https://github.com/jtrefry/rattle-web) for websites and web apps, or [rattle-tiny-api](https://github.com/jtrefry/rattle-tiny-api) for JSON APIs. They are frameworks for building with AI, where the compiler checks the work, and this library is one of their parts. Use it directly for something of your own.

## An example

```rust
#![dialect(Rust)]
#![never_panics]

use std::io::Write;

use gzip::{compress, decompress, Compression, Deflater, Error};

fn shrink() -> Result<String, Error> {
    // A whole file. Unpacking takes a limit, so a small input cannot fill the memory.
    let mut page = String::new();
    for number in 0..1000 {
        page.push_str(&format!("<li>Line {number} of the list</li>\n"));
    }
    let small = compress(page.as_bytes(), Compression::best());
    let back = decompress(&small, 1024 * 1024)?;

    // Messages on one connection. Each is packed with help from the ones before it.
    let mut stream = Deflater::new(Compression::fast());
    let first = stream.message(br#"{"player":"scout","x":12.5,"z":-3.25,"bites":0}"#);
    let second = stream.message(br#"{"player":"scout","x":12.6,"z":-3.25,"bites":0}"#);

    Ok(format!(
        "page {} -> {} bytes, same again: {}\nmessages 47 -> {} bytes, then 47 -> {} bytes\n",
        page.len(), small.len(), back == page.as_bytes(), first.len(), second.len(),
    ))
}

fn main() {
    let (Ok(text) | Err(text)) = shrink().map_err(|error| error.to_string());
    let _ = std::io::stdout().write_all(text.as_bytes());
}
```

It prints:

```text
page 29890 -> 2385 bytes, same again: true
messages 47 -> 52 bytes, then 47 -> 12 bytes
```

CI builds this program on every change, and the compiler proves that it cannot panic.

## How small

Raw DEFLATE at level 9, against Python 3.12's zlib, from `scripts/crosscheck.sh`:

| Input | Bytes | rattle-gzip | zlib |
|---|---:|---:|---:|
| HTML list | 307,780 | 25,476 | 25,448 |
| JSON array | 823,505 | 62,425 | 62,395 |
| Program binary | 2,000,000 | 994,755 | 994,194 |
| Random bytes | 300,000 | 300,050 | 300,095 |
| Zeros | 1,000,000 | 985 | 985 |

Use `Compression::best()` for files packed once, when you build or start, and a low level for what is packed for each request.

It works as zlib does: LZ77 with hash chains over a 32 KiB window, and lazy matching from level 4 up. Each block of up to 32,768 tokens is written stored, with the fixed code, or with a Huffman code of its own, whichever is smallest.

## Reference

The public names follow the Rust [`flate2`](https://docs.rs/flate2) crate.

| Take | To get |
|---|---|
| `compress(data, level)` | A gzip file. The same input always gives the same bytes |
| `decompress(data, limit)` | What was in it, with its checksum and length checked |
| `deflate(data, level)`, `inflate(data, limit)` | Raw DEFLATE, with no wrapper |
| `Deflater::new(level)`, then `message(data)` | Messages on one connection, each packed with help from the ones before it |
| `Compression::new(0..=9)`, `none`, `fast`, `best`, `default` | A level. The default is 6 |
| `crc32(data)`, `Crc32` | The checksum alone |
| `Error` | `Truncated`, `Invalid`, `TooLarge`, or `Checksum` |

## What a stranger can send

- **A tiny file that unpacks to gigabytes.** `decompress` and `inflate` stop with `TooLarge` before they pass your limit.
- **A broken or altered file.** Bad codes, distances, lengths, block types, flags, and checksums are refused, and so is anything after the end.
- **Text beside a secret.** Sizes can leak what was packed together. Do not pack a secret in one stream with text that a stranger chose.

## Tests

- Round trips at all ten levels over empty input, one to three bytes, zeros, repeats, text, random data at and past the 65,535-byte stored block size, and a mix
- Streams from zlib (dynamic and fixed blocks) and Python's `gzip`, including a file name in the header
- Sizes held within 1% of zlib level 9, and level 1 no larger than zlib's
- Truncation at every byte, and bit flips at every byte, never decoding to wrong data
- Streams of messages at all ten levels, past where the window slides
- Output limits, header and trailer checks, and RFC 1951's canonical code example

`scripts/crosscheck.sh` builds `gzip_cli` and checks it against Python's zlib in both directions at every level, over text, JSON, a program binary, random bytes, zeros, and empty input.

## See it in a live game

[![A hiker on a forest path at a coiled golden rattlesnake, with a red ring that shows how far it can bite.](https://raw.githubusercontent.com/jtrefry/rattle-trail/main/docs/images/trail.jpg)](https://rattletrail.com)

**[Play Rattle Trail now](https://rattletrail.com)**, free in your browser. It is a multiplayer 3D game, and the showcase for the whole family. Its live updates are packed with this library, and shrink to about 3.5% of their size. The [game's code](https://github.com/jtrefry/rattle-trail) is open too.

## Try it

Rattle builds on x86-64 Linux. You need `git`, `curl`, and [Bazelisk](https://github.com/bazelbuild/bazelisk) installed as `bazel`. The compiler and the libraries sit side by side in one folder:

```sh
mkdir rattle-dev && cd rattle-dev
git clone https://github.com/anthropics/rattle
git -C rattle checkout 3237c1496bb7566637d2bacf51c67d8c984d4e56
git clone https://github.com/jtrefry/rattle-gzip

# A prebuilt compiler, so you need not bootstrap it
mkdir -p rattle/rattle/build
curl -fsSL -o rattle/rattle/build/rattle https://github.com/jtrefry/rattle-tiny-api/releases/download/rattle-3237c14/rattle
echo "f33002fbf311d44a0c1d4df229dbcbed5bdb06e401a992fb12f615fdc35747e0  rattle/rattle/build/rattle" | sha256sum -c
chmod +x rattle/rattle/build/rattle
```

Then run the program above:

```sh
cd rattle-gzip && bazel run //:shrink
```

The first build also checks the proofs of the standard library, which takes 10 minutes or more. Later builds reuse them.

## Use it in your app

Add this to `MODULE.bazel`, and `@rattle_gzip//:gzip` to the `deps` in `BUILD.bazel`:

```
bazel_dep(name = "rattle_gzip")
local_path_override(
    module_name = "rattle_gzip",
    path = "../rattle-gzip",
)
```

Rattle has no package registry, so an app names the folder of each library it uses.

## Read this before you ship

- **Rattle is a research preview.** Anthropic says it is not security audited and should not be used in production. The same goes for this library.
- **What is proved:** memory safety, and that no function here can panic, whatever it is given. The rest is tested, not proved. Rattle's [threat model](https://github.com/anthropics/rattle/blob/main/rattle/docs/THREAT_MODEL.md) says what its proofs rest on.
- **Running out of memory** still ends the process.

## The family

| Repo | What it is |
|---|---|
| [rattle-web](https://github.com/jtrefry/rattle-web) | Websites and web apps: pages, sign-in, sessions, assets |
| [rattle-tiny-api](https://github.com/jtrefry/rattle-tiny-api) | JSON APIs: keys, a store, OpenAPI |
| [rattle-axum](https://github.com/jtrefry/rattle-axum) | The routes, extractors, WebSockets, and server under both |
| [rattle-http](https://github.com/jtrefry/rattle-http), [rattle-json](https://github.com/jtrefry/rattle-json), [rattle-crypto](https://github.com/jtrefry/rattle-crypto), [rattle-postgres](https://github.com/jtrefry/rattle-postgres), [rattle-gzip](https://github.com/jtrefry/rattle-gzip) | The parts, each usable alone |
| [rattle-trail](https://github.com/jtrefry/rattle-trail) | The showcase: a multiplayer 3D game. [Play it now](https://rattletrail.com) |

To work on this library, start with [AGENTS.md](AGENTS.md), and test with `bazel test //...` and `scripts/crosscheck.sh`. The [architecture](https://github.com/jtrefry/rattle-tiny-api/blob/main/docs/architecture/README.md) and [coding patterns](https://github.com/jtrefry/rattle-tiny-api/blob/main/docs/architecture/patterns.md) are shared by the whole family.

The snake at the top is Frostbite, one of the rare ones to be found in [Rattle Trail](https://github.com/jtrefry/rattle-trail).

MIT License. See [LICENSE](LICENSE). An independent project, not affiliated with Anthropic.
