# ProEngine QA harness

This read-only project harness runs the supplied ProEngine executable against deterministic expected-value checks, 5,000 seeded arithmetic expressions by default, large-list/string/nesting boundaries, and invalid-input cases. It does not compile, edit, or write into the project. Temporary `.proengine` scripts are created under the operating system temp directory and removed at the end.

## Run

```powershell
pwsh -NoProfile -File .\ProEngine-QA.ps1 `
  -Executable 'C:\path\to\matching\FinalEngine.exe' `
  -ProjectRoot 'C:\path\to\source\ProEngine' `
  -ReportPath "$env:TEMP\proengine-qa-report.json"
```

Use a source-matched executable. The Desktop source currently reports CLI version `31.2.7` in `main.cpp`, while its GUI reports `31.3.0`; the separately installed executable may not correspond to either source snapshot. The harness does not claim an overall correctness percentage and does not use the installed app automatically.

## Controls

- `-RandomCases 5000`: deterministic randomized integer-expression cases (range 1–50,000).
- `-Seed 20261208`: change or reproduce the generated cases.
- `-ProjectRoot <path>`: also run that project's existing `qa_test_suite.pro` and treat reported assertion failures or a missing summary as failure.
- `-TimeoutSeconds 60`: per-process timeout; timed-out processes are stopped.
- `-SkipExpectedErrors`: skip negative-input checks.
- `-ReportPath <path>`: optional JSON report. Without it, results are printed only.

When a numeric batch fails, the harness bisects it to find individual failing cases. Expected-error probes run in separate processes so one rejected input cannot suppress later checks. A crash or timeout is reported as a failure/timeout, not counted as a valid rejection.

## Current coverage and limits

The first pass covers arithmetic precedence, parentheses, negative and zero values, exact division, basic math builtins, a large-integer cancellation case, thousands of seeded expression trees, a 2,048-element list, a 65,536-character string, 64 nested parentheses, and controlled rejection of 256 nested parentheses. It also checks selected malformed/runtime-invalid inputs. It does not establish mathematical correctness for every subsystem. Separate test groups should be added for the parser grammar, symbolic differentiation/integration/solving, complex numbers, matrices, tensors, autograd, GUI workflows, and broader resource/performance limits, each with independently verified expected answers. The existing `qa_test_suite.pro` has no trustworthy machine-readable exit status, so this harness checks its output summary and assertion markers when invoked with `-ProjectRoot`.

