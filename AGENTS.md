# Agent notes

- This library decodes untrusted input. Every decode path stays bounded by the caller's limit, and every change to the decoder needs a test that fails without it.
- Develop on the Linux VM. Build and run there.
- Work on a branch. Commit and push only when asked.
- One change at a time.
- Follow RFC 1951 and RFC 1952, and `flate2` for public names.
- Keep this library minimal: gzip and raw DEFLATE only, for what the Rattle web libraries use.
- Keep the library proved. Do not add `proved = False` targets.
- Use the Rust dialect, Bazel, and MIT headers: copyright 2026 James Trefry.
- A change is done when `bazel test //...` and `scripts/crosscheck.sh` pass.
- Local Bazel builds use sibling clones under the parent folder. Publish with a git tag.
