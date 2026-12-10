# OmniCapsule fork of gen4recomp

This fork builds the Windows and Linux x64 `nativeplat` app for the OmniCapsule launcher.

- Upstream: [sohamb117/gen4recomp](https://github.com/sohamb117/gen4recomp).
- `main` mirrors upstream and only ever fast-forwards. `omnicapsule` (the default branch) is `main` plus
  our release workflow and our own fix commits.
- Every push to `omnicapsule` builds a GitHub release tagged `build-<sha9>` with
  `nativeplat-windows-x64.zip`, `nativeplat-linux-x64.tar.gz` and their `.sha256`.
- Packages contain no game data. The app reads your own ROMs; the CI fails if an archive holds
  `.nds .srl .gba .sav .3ds .cxi .cci .cia` files.
- Synced with upstream by the `omnicapsule-engines` repo. Fixes we write here should be offered upstream.
