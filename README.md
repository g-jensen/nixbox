# nixbox

## Quick Start

Requirements: `podman`

Run: `./nixbox`

Add to your path: `ln -s $PWD/nixbox <somewhere on your path>/nixbox`

## Guide

Configuration can be edited in `workspace/flake.nix`.

There are different profiles. By default, the `nixbox` script uses the `default` profile in `flake.nix`. There is an example `python` profile which you can run by specifying: `nixbox python`.

You can specify what programs each profile will have. There is a `common` variable containing `nix`, `cacert`, and `git` which is added to each profile, so each profile will have those programs. Additionally, you can see the `default` profile specifies `ripgrep` and `vim` while the `python` profile specifies `python3` and `uv`.
