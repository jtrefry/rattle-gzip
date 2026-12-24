#!/bin/bash
# Copyright 2026 James Trefry
# SPDX-License-Identifier: MIT
#
# Check gzip_cli against Python's zlib in both directions, at every level,
# over text, binary, random, and empty inputs. Run on x86-64 Linux.
set -euo pipefail
cd "$(dirname "$0")/.."
bazel build //:gzip_cli "$@"
cli="$(bazel cquery --output=files //:gzip_cli "$@" 2>/dev/null | head -1)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

python3 - "$work" <<'PY'
import os, sys
work = sys.argv[1]
def put(name, data):
    open(os.path.join(work, name), "wb").write(data)
put("empty", b"")
put("one", b"x")
put("page.html", b"".join(b'<li class="task" data-id="%d">Task %d: ship the page</li>\n' % (i, i) for i in range(5000)))
put("random", os.urandom(300000))
put("zeros", bytes(1000000))
put("json", b"[" + b",".join(b'{"id":%d,"name":"item %d","done":%s}' % (i, i % 13, b"true" if i % 2 else b"false") for i in range(20000)) + b"]")
put("binary", open(sys.executable, "rb").read()[:2000000])
PY

failures=0
for file in "$work"/*; do
  [[ "$file" == *.gz ]] && continue
  for level in 0 1 2 3 4 5 6 7 8 9; do
    "$cli" "$level" < "$file" > "$file.$level.gz"
    if ! python3 -c 'import gzip,sys; sys.exit(gzip.decompress(open(sys.argv[1],"rb").read()) != open(sys.argv[2],"rb").read())' "$file.$level.gz" "$file"; then
      echo "FAIL zlib could not read level $level of $(basename "$file")"
      failures=$((failures + 1))
    fi
    "$cli" -s "$level" < "$file" > "$file.$level.gz"
    if ! python3 -c 'import sys,zlib; sys.exit(zlib.decompressobj(-15).decompress(open(sys.argv[1],"rb").read()) != open(sys.argv[2],"rb").read())' "$file.$level.gz" "$file"; then
      echo "FAIL zlib could not read the level $level stream of $(basename "$file")"
      failures=$((failures + 1))
    fi
    "$cli" "$level" < "$file" > "$file.$level.gz"
  done
  python3 -c 'import gzip,sys; sys.stdout.buffer.write(gzip.compress(open(sys.argv[1],"rb").read(), 9, mtime=0))' "$file" > "$file.py.gz"
  if ! "$cli" -d < "$file.py.gz" | cmp -s - "$file"; then
    echo "FAIL gzip_cli could not read Python's gzip of $(basename "$file")"
    failures=$((failures + 1))
  fi
  python3 -c '
import os, sys, zlib
f = sys.argv[1]; n = os.path.getsize(f)
ours = os.path.getsize(f + ".9.gz") - 18
c = zlib.compressobj(9, zlib.DEFLATED, -15); theirs = len(c.compress(open(f, "rb").read()) + c.flush())
print("%-10s %9d bytes  ours %9d  zlib %9d" % (os.path.basename(f), n, ours, theirs))' "$file"
done
if [ "$failures" -ne 0 ]; then
  echo "$failures failures"
  exit 1
fi
echo "all checks passed"
