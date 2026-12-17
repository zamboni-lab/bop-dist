#!/usr/bin/env bash
set -euo pipefail

# Usage: scripts/buildinfo.sh [source_commit] [rustc_version]
# Generates SHA256SUMS and BUILDINFO.json from the binaries in the repository root.

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

SOURCE_COMMIT="${1:-unrecorded (pre-traceability v1.1.7 build, 2026-11-30)}"
RUSTC_VERSION="${2:-unknown}"
BUILD_DATE_UTC="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
SOURCE_NOTE=""
if [[ "$SOURCE_COMMIT" == unrecorded* ]]; then
  SOURCE_NOTE="Committed 2026-11-30; predates source commit 42cc506c/02f4284d and bop 1.1.8 BUILD_SHA embedding. Rebuild all three binaries from a tagged >=1.1.8 release."
fi

BINARIES=("bop" "bop.exe" "bop-macos-arm")
for bin in "${BINARIES[@]}"; do
  if [[ ! -f "$bin" ]]; then
    echo "error: missing expected binary '$bin'" >&2
    exit 1
  fi
done

sha256sum "${BINARIES[@]}" > SHA256SUMS

python3 - "$SOURCE_COMMIT" "$RUSTC_VERSION" "$BUILD_DATE_UTC" "$SOURCE_NOTE" "${BINARIES[@]}" <<'PY'
import hashlib
import json
import os
import platform
import re
import shutil
import stat
import subprocess
import sys
import tempfile

source_commit, rustc_version, build_date, source_note, *binaries = sys.argv[1:]

PLATFORMS = {
    "bop": "linux-x86_64",
    "bop.exe": "windows-x86_64",
    "bop-macos-arm": "macos-arm64",
}

entries = []
for name in binaries:
    data = open(name, "rb").read()
    sha256 = hashlib.sha256(data).hexdigest()
    size_bytes = len(data)
    plat = PLATFORMS.get(name, "unknown")

    version_output = "unavailable on host OS"
    if name == "bop" and platform.system() == "Linux" and platform.machine() in ("x86_64", "amd64"):
        with tempfile.TemporaryDirectory() as tmpdir:
            tmp_bin = os.path.join(tmpdir, "bop")
            shutil.copy2(name, tmp_bin)
            os.chmod(tmp_bin, os.stat(tmp_bin).st_mode | stat.S_IXUSR)
            try:
                out = subprocess.check_output([tmp_bin, "--version"], stderr=subprocess.STDOUT, timeout=10)
                version_output = out.decode("utf-8", errors="replace").strip()
            except Exception as exc:
                version_output = f"error: {exc}"
    else:
        m = re.search(rb"BOP! v[0-9]+\.[0-9]+\.[0-9]+[^\x00\r\n]*", data)
        if m:
            version_output = f"embedded string: {m.group(0).decode('ascii', errors='replace')}"

    entries.append({
        "file": name,
        "platform": plat,
        "size_bytes": size_bytes,
        "sha256": sha256,
        "version_output": version_output,
        "source_commit": source_commit,
        "rustc_version": rustc_version,
        "generated_utc": build_date,
    })

doc = {
    "schema_version": 1,
    "generated_utc": build_date,
    "note": source_note,
    "binaries": entries,
}

with open("BUILDINFO.json", "w", encoding="utf-8") as f:
    json.dump(doc, f, indent=2)
    f.write("\n")
PY

sha256sum -c SHA256SUMS
