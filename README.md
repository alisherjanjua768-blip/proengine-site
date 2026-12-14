# ProEngine

ProEngine's GitHub repository keeps versioned source snapshots, QA results, installer releases, and the website. **v31.3.1 is the current release.** v31.3.0 and earlier release assets remain available in GitHub Releases.

## Current release

- [v31.3.1 installer and source archive](https://github.com/alisherjanjua768-blip/proengine-site/releases/tag/v31.3.1)
- [v31.3.1 source, QA, dependencies, and install record](source/versions/v31.3.1/README.md)
- [Source snapshot index](source/README.md)
- [Website](index.html)

The v31.3.1 source-bound QA run passed 5,014 arithmetic assertions, nine invalid-input probes, and the existing 27-case engine suite. Its audit verifies a clean source build, a bundled Python runtime, zero unresolved imports across 152 packaged PE files, and installation of the same executable hash that was tested. No model weights are bundled; local LLM inference requires a user supplied model.

The installer installs into a versioned folder, preserving prior folders. This build has no Start Menu shortcut or Programs uninstall entry; remove it by deleting its version folder.

No project-wide license is asserted here. Third-party notices remain with their respective sources.
