# Agent notes

- **Before you change anything, read the [framework goals](https://github.com/jtrefry/rattle-framework/blob/main/docs/goals.md) and [how the libraries fit together](https://github.com/jtrefry/rattle-framework/blob/main/docs/dependencies.md).** If a change works against them, stop and raise it. The [rules for every library](https://github.com/jtrefry/rattle-framework/blob/main/AGENTS.md) are there too.
- This library decodes untrusted input. Every decode path stays bounded by the caller's limit, and every change to the decoder needs a test that fails without it.
- Develop on the Linux VM. Build and run there.
- Work on a branch. Commit and push only when asked.
- One change at a time.
- Follow RFC 1951 and RFC 1952, and `flate2` for public names.
- Keep this library minimal: gzip and raw DEFLATE only, for what the Rattle web libraries use.
- Keep the library proved. Do not add `proved = False` targets.
- Use the Rust dialect and Bazel. Start each file with `SPDX-License-Identifier: MIT`. Put no copyright notice of our own on anything, and keep every notice of an outside project.
- A change is done when `bazel test //...` and `scripts/crosscheck.sh` pass.
- Local Bazel builds use sibling clones under the parent folder. Publish with a git tag.
