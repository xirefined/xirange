- For contributors: releases are made on GitHub (Actions, "prepare release"), from main, when the maintainer decides:
  the `changes/` files are gathered into the changelog then, and the version set then. A change or a pull request no
  longer touches the version or CHANGELOG.md (a pull request that does is refused); a test build's fourth number
  (0.4.0.7) comes from git when it is built (`tools/xiver.py build`), and `tools\install.ps1` names Windower's DLL and
  the installed copies with it. `bash tools/release.sh build` and `release` are gone; `bash tools/ci.sh` runs what
  GitHub checks.
