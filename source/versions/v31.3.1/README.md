# ProEngine v31.3.1

Current source snapshot and installed release. The release fixes list append/pop/insert, checked tensor indexing, closure assignment, and the Python runtime bridge.

## Contents and verification

The complete portable source archive is attached to the [v31.3.1 GitHub Release](https://github.com/alisherjanjua768-blip/proengine-site/releases/tag/v31.3.1). This folder contains the per-file source manifest, checksums, dependency/install audit, and Inno Setup recipe.

The clean source-bound build used Qt 6.11.2, GCC 16.2.0, GNU Make 4.4.1, and MSYS2 UCRT64. It passed 5,014 numeric assertions, nine expected-error probes, and 27 existing engine-suite checks. Runtime verification checked 152 PE files with zero unresolved imports and executed Python's bundled `json` module with MSYS2 removed from PATH. The installed executable hash matches the tested build.

The installer is version scoped at `Documents/Codex/ProEngine/versions/v31.3.1`. Earlier versions remain alongside it. This installer does not write registry entries or shortcuts and therefore has no Programs uninstall entry; remove its folder manually. Local LLM model weights are optional and not bundled.
