# bop!

**`bop`** is a standalone tandem mass spectrometry CLI combining five top-level commands:

- **`annotate`**: Takes a precursor compound (SMILES, 2D/3D `.mol`/`.sdf`, 3D `.xyz`, batch `.smi`/`.txt`/`.tsv`/`.csv`/`.sdf` file, or a licensed closed-world `PubChem` lookup via `--formula` or `--precursor-mz`) together with observed MS/MS fragment `m/z` values, and outputs ranked candidate fragment SMILES structures, elemental formulas, mass errors, and confidence scores.
- **`predict`**: Generates CID MS/MS spectra across user-specified collision energies (`-e`/`--energy`) from a SMILES string, a list of SMILES, or a `.csv` file with SMILES.
- **`--depict`** (`-d`, available on licensed `annotate` and `predict`): Renders tight, vertically elongated **portrait fragmentation trees** to `.svg`, `.png`, `.jpg`/`.jpeg`, `.pdf`, `.html`, `.dot`, or `.mmd` (emitting `<stem>_0001.<ext>`, etc. for batch/isomer sets).
- **`activate`**, **`deactivate`** (alias `reset`), **`status`**: Claims a one-time license token (`<host:port>/<64-hex-secret>`) into `bop.lic`, inspects active licensing status, and removes local license files.

**Copyright & License**: (c) Zamboni Lab, ETH Zurich. See [`LICENSE`](LICENSE).

---

## Binaries & Traceability

Checksums and build provenance are recorded by [`scripts/buildinfo.sh`](scripts/buildinfo.sh) in [`SHA256SUMS`](SHA256SUMS) and [`BUILDINFO.json`](BUILDINFO.json):

| File | Platform | Status |
| :--- | :--- | :--- |
| `bop.exe` | Windows x86-64 | Legacy `v1.1.7` CLI (`2026-11-30`, predates `1.1.8` SHA embedding; rebuild pending) |
| `bop` | Linux x86-64 / WSL2 | Legacy `v1.1.7` CLI (`2026-11-30`, predates `1.1.8` SHA embedding; rebuild pending) |
| `bop-macos-arm` | macOS Apple Silicon | Legacy `v1.1.7` CLI (`2026-11-30`, predates `1.1.8` SHA embedding; rebuild pending) |

Verify integrity locally with `sha256sum -c SHA256SUMS`. Note that the currently committed binaries were built before the `2026-12-07` public-mode/fallback changes and the `v1.1.8` `bop --version` commit-SHA traceability update in `zamboni-lab/bop`, and must be rebuilt across Linux, Windows, and macOS from a tagged `bop >= 1.1.8` release.

`bop.exe`, `bop`, and `bop-macos-arm` ship with no external model files (`data/cid_prior.bin` is embedded in encrypted form inside the executable); `predict`, online licensing, and metered features require an online license check against `zamboni-licensing`, and `.pdf` depiction requires Python with `matplotlib`, RDKit, and Pillow.

---

## Licensing & Execution Modes

*(Synced with `zamboni-lab/bop` `README.md`; note that the legacy `v1.1.7` binaries currently checked in predate the `2026-12-07` public-anon and trial-fallback updates in source.)*

Use `bop status` to inspect active license details and live daily quota usage (no `[bop] License:` banner is emitted on `stderr`):

- **Unlicensed / Public Free Mode (no paid `bop.lic`)**:
  - Auto-enrolls an anonymous public credential with `zamboni-licensing` when online and allows **`annotate` only** for **1 compound at a time** (SMILES or single-compound structure file, CID `full` preset, 3D geometry, `cid-prior=none`, at most `PUBLIC_MAX_ENERGIES = 4` collision energies), with server-tracked pacing and a fixed **60-second wait** before printing results.
  - Fails closed (exit code `77`) on `predict`, multi-compound batch inputs (`--input`, multi-record `.sdf`), `--formula`, `--precursor-mz`, `.msp`/`.msp.zip`/`.lib3`, `--depict`/`-F svg|png|pdf|ps`, `--msn`, non-`full` `--preset`, stage overrides, `--2d`, and `>4` collision energies.
- **Licensed (`bop.lic` verified against `zamboni-licensing`)**:
  - Unlocks `predict` (SMILES, SMILES list, or `.csv` with SMILES), batch `annotate` and `predict` with no 60-second delay, closed-world `PubChem` isomer retrieval (`annotate --formula`, `annotate --precursor-mz`), NIST ZIP64 `.msp.zip` and `masster`-compatible `SQLite3` `.lib3` spectral library export, `--depict`, and multi-stage `--msn` pipelines according to server-defined limits and feature flags (`max_batch_compounds`, `max_isomers_per_query`, `max_energies_per_query`).
  - On trial-restricted tiers whose grant omits `prior_unseal_key_hex`, `predict --cid-prior default` falls back to physics-only prediction (`cid_prior=none`), prints a one-line notice on `stderr`, and records `cid_prior=none` in exported metadata; explicit `--cid-prior cid-prior` fails closed with exit code `77`.

---

## Quick Start

### 1. Public Free `annotate` (1 compound, 60-second delay)

```powershell
# Windows (PowerShell / CMD) - Citrulline with included peak list:
.\bop.exe annotate -c "NC(=O)NCCCC(N)C(=O)O" -f examples\citrulline_fragments.txt

# Linux / WSL2 (Bash):
chmod +x ./bop
./bop annotate -c "NC(=O)NCCCC(N)C(=O)O" -m "159.0764, 158.0924, 141.0659, 116.0706, 113.0709, 70.0651"
```

### 2. Activate, Check Status, or Deactivate/Reset a License

```powershell
.\bop.exe activate <host:port>/<64-hex-secret>
.\bop.exe status
.\bop.exe deactivate   # or: .\bop.exe reset
```

### 3. Licensed `predict`

```powershell
# Predict multi-energy CID spectra for a SMILES string -> .msp.zip + portrait tree depiction:
.\bop.exe predict -c "CC(=O)Oc1ccccc1C(=O)O" -e 15,25,40 -o aspirin.msp.zip -d aspirin_pred.svg

# Predict spectra for an inline list of SMILES -> SQLite3 .lib3 + depictions:
.\bop.exe predict "CC(=O)Oc1ccccc1C(=O)O" "CN1C=NC2=C1C(=O)N(C(=O)N2C)C" -e 20,35 --include-frag-smiles -o list.lib3 -d list_pred.svg

# Predict spectra from a CSV file containing SMILES -> SQLite3 .lib3:
.\bop.exe predict --input compounds.csv -e 20 -o cand.lib3
```

### 4. Licensed Batch & Structure `annotate`

```powershell
# Batch SMILES file -> .lib3 spectral library + numbered portrait depictions:
.\bop.exe annotate --input compounds.smi -m "163.0390, 121.0284, 93.0335" -o results.lib3 -d trees.svg

# Closed-world PubChem annotation from formula:
.\bop.exe annotate --formula C9H8O4 -m "163.0390, 138.0311, 121.0284, 93.0335" -F json -o report.json
```

---

## Command-Line Reference

### Global Options & Top-Level Commands

```text
BOP! v1.1.7 - Zamboni Lab, ETH Zurich

Usage: bop.exe [OPTIONS] <COMMAND>

Commands:
  annotate    Annotate MS/MS fragment m/z values with ranked SMILES and formulas
  predict     Predict MS/MS spectra (requires active license)
  activate    Claim and save a one-time license token (<host:port>/<64-hex-secret>) into bop.lic
  deactivate  Remove local license certificate file(s) and return to Unlicensed Public Free Mode [alias: reset]
  status      Inspect license state, details, and daily quota usage
  help        Print this message or the help of the given subcommand(s)

Options:
      --license <LICENSE>          Explicit path to bop.lic
      --license-server <ENDPOINT>  Licensing server endpoint override (<host>:<port> or http://...)
      --threads <THREADS>          Optional cap on Rayon worker threads
  -h, --help                       Print help
  -V, --version                    Print version
```

### License Management Options

- `bop activate <TOKEN> [-o, --out <OUT>]`: Save the claimed certificate to a custom path (defaults to `--license` or `./bop.lic`).
- `bop deactivate [-f, --file <FILE>]` (alias `bop reset`): Remove the specified or discovered local certificate file.
- `bop status`: Print active mode, license details, live or cached daily/total query usage and remaining quota, expiry, and servers.

### `bop annotate` Key Options

```text
  -c, --compound <COMPOUND>              SMILES or structure file (.mol, .sdf, .xyz) [aliases: --smiles, --mol]
      --input <INPUT>                    Batch file (.smi, .txt, .tsv, .csv, .mol, .sdf, .xyz; licensed)
      --formula <FORMULA>                Precursor formula for closed-world PubChem lookup via server (licensed)
      --precursor-mz <PRECURSOR_MZ>      Precursor m/z for closed-world PubChem lookup via server (licensed)
  -m, --mz <MZ>...                       Fragment m/z values or peak list file [aliases: --fragments, --peaks]
  -f, --mz-file <MZ_FILE>                Peak list file (.txt, .csv, .tsv, .mgf, .msp)
  -a, --adduct <ADDUCT>                  Precursor adduct(s) (e.g. "[M+H]+", "[M-H]-", "[M+Na]+")
      --polarity <POLARITY>              Ion polarity when --adduct is omitted (pos, neg, both, ei)
      --max-isomers <COUNT>              Max PubChem isomers retrieved per query [default: 500]
      --limit <LIMIT>                    Optional cap on total compounds processed
      --geom <GEOM>                      auto, 2d, 3d [default: 3d; unlicensed: 3d only]
      --2d / --3d                        Force 2D (licensed) or 3D input geometry
  -e, --energies <ENERGIES>              CID collision energies (eV / V) [default: 20,30,40]
      --msn <MSN>                        Multi-stage pipeline (e.g. "CID 25 @ 159.08 -> CID 30"; licensed)
  -t, --tol <TOL>                        Mass matching tolerance in Daltons [default: 0.05]
  -k, --top-k <TOP_K>                    Max candidate structures per fragment m/z [default: 3]
  -F, --format <FORMAT>                  default, table, smiles, csv, tsv, json, msp, msp.zip, lib3, svg, png, jpg, jpeg, pdf, html, dot, mermaid
  -o, --out <OUT>                        Output path (auto-detects extension)
  -d, --depict <DEPICT>                  Portrait tree image/document path (aliases: --tree, --image, --plot)
      --include-frag-smiles              Include fragment SMILES in .msp, .msp.zip, or .lib3 exports
```

### `bop predict` Key Options

Accepts positional SMILES arguments (`bop predict SMILES1 SMILES2 ...`), `-c`/`--compound`, or `--input`:

```text
  -c, --compound <COMPOUND>              SMILES string, comma/newline-separated SMILES list, or .smi/.csv path [aliases: -s, --smiles]
  -i, --input <INPUT>                    Batch SMILES list (.smi, .txt) or CSV file with SMILES (.csv)
  -e, --energy <ENERGY>                  Comma-separated CID collision energies (V / eV) [default: 20]
  -a, --adduct <ADDUCT>                  Precursor adduct(s)
      --polarity <POLARITY>              pos, neg, both, ei [default: pos]
      --limit <LIMIT>                    Optional cap on total compounds processed
      --no-isotopes                      Disable M+1 / M+2 natural isotope envelopes
      --include-frag-smiles              Include fragment SMILES annotations in exports and depictions
  -F, --format <FORMAT>                  default, table, msp, msp.zip, lib3, mgf, csv, json, svg, png, jpg, jpeg, pdf, html, dot, mermaid
  -o, --out <OUT>                        Output path (.msp.zip, .lib3, .msp, .mgf, .csv, .json, depiction)
  -d, --depict <DEPICT>                  Portrait tree image/document path
```

---

## Included Example Files (`examples/`)

- **2D `.mol` (`examples/aspirin_2d.mol`)**:
  ```powershell
  .\bop.exe annotate -c examples\aspirin_2d.mol -m "163.0390, 139.0390, 121.0284, 93.0335, 43.0178" -d aspirin.svg
  ```
- **3D `.xyz` (`examples/caffeine_3d.xyz`)**:
  ```powershell
  .\bop.exe annotate -c examples\caffeine_3d.xyz -m "195.0877, 138.0662, 110.0713, 83.0604, 69.0447" -k 1
  ```
- **Negative ion mode (`--adduct "[M-H]-"`)**:
  ```powershell
  .\bop.exe annotate -c "NC(CCCC(=O)O)C(=O)O" --adduct "[M-H]-" -m "142.0504, 116.0712, 98.0606"
  ```
- **Sodiated `[M+Na]+` precursors**:
  ```powershell
  .\bop.exe annotate -c "OCC1OC(O)C(O)C(O)C1O" --adduct "[M+Na]+" -m "203.0526, 185.0420, 143.0315, 83.0104"
  ```
- **Portrait tree formats (`.svg`, `.png`, `.jpg`, `.pdf`, `.html`, `.dot`, `.mmd`)**:
  ```powershell
  .\bop.exe annotate -c "CC(=O)Oc1ccccc1C(=O)O" -m "163.0390, 139.0390, 121.0284, 93.0335" -d aspirin_tree.png
  ```
  PDF output uses Python with `matplotlib`/RDKit/Pillow when available; SVG, PNG, JPEG, HTML, DOT, and Mermaid render built-in with zero external dependencies.
