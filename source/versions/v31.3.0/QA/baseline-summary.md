# Baseline test run (diagnostic executable)

- Executable: installed v31.3.0-test build (absolute path omitted)
- Source tree: packaged `source/ProEngine/` (the source executable match is unverified)
- Seed: `20261208`
- Numeric expected-value assertions: **5,014 passed** (5,000 generated + 14 fixed/stress)
- Invalid/boundary probes: **7 passed**
- Existing project QA script: **FAILED** — `[Script Error] Undefined variable 'mean'`
- Overall process: **FAIL (exit 1)**, as expected when any suite component fails

The installed executable searches its installation directory for `stdlib.pro` before the project working directory. It therefore did not load the source snapshot's standard-library file for this run. Rebuild the executable from this source snapshot and rerun before treating the `mean` failure as a source-code defect or claiming release QA completion. The complete machine-readable result is in `baseline-test-run.json`.

