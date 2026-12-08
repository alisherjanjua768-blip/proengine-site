# ProEngine v31.3.0 source snapshot

This is the source snapshot for the public v31.3.0 GUI release. The release notes state that the mathematical engine is unchanged from v31.2.7; accordingly, `source/ProEngine/main.cpp` still prints CLI version 31.2.7 while `main_gui.cpp` identifies the GUI as 31.3.0. The version labels are therefore consistent with the published release history.

## Contents

- `source/ProEngine/` — the main application and bundled AsmJit/Highway dependency sources.
- `source/ProIDE/` — a separate, incomplete IDE prototype from the same Desktop folder.
- `QA/ProEngine-QA.ps1` — deterministic and seeded arithmetic checks, boundary cases, negative input checks, and optional invocation of the source tree's `qa_test_suite.pro`.
- `source-manifest.csv` — relative path, byte size, and SHA-256 for each packaged source and QA file.
- `SHA256SUMS.txt` — archive and manifest checksums.
- `ProEngine-v31.3.0-source.zip` — portable archive of the `source/` and `QA/` trees.

## Rebuild and run QA

Build with the matching Windows/MSYS2 UCRT64, Qt 6, C++20, and external dependencies declared in `source/ProEngine/FinalEngine.pro`. Run the QA harness with the resulting executable and this source directory:

```powershell
pwsh -NoProfile -File .\QA\ProEngine-QA.ps1 `
  -Executable 'C:\path\to\FinalEngine.exe' `
  -ProjectRoot .\source\ProEngine `
  -ReportPath "$env:TEMP\proengine-qa-report.json"
```

The executable must be built from this snapshot for a source-specific result. The test baseline records the installed test executable separately and marks its source match as unverified. The source tree's existing `qa_test_suite.pro` may expose failures; the harness records those and exits nonzero.

## Provenance and exclusions

Copied from the local Desktop source folders on 2026-12-08. It includes 543 main-project files and 57 ProIDE files after filtering. The originals were not edited. Local `.git`, IDE state, `.continue`, build directories and objects, logs, backup files, and `New Text Document.txt` were excluded. Project sources remain unchanged.

The main qmake project links external dependencies (including Qt 6, Python, Arrow, llama.cpp, OpenBLAS, and GiNaC). This source archive does not include the external MSYS2 installation or a built executable. No root project license was found; AsmJit carries its Zlib notices in source headers, and Highway license files are included.

## Baseline status

See `QA/baseline-summary.md` and `QA/baseline-test-run.json`. The available installed executable passed the harness's numeric corpus but failed when running the source QA script because it resolved `mean` from the installed runtime library rather than the source snapshot. That run is diagnostic only and is not a source-matched release certification.

