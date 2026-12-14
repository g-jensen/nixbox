# nixbox

## Quick Start

Requirements: `podman` and `podman-compose` (or `docker`; see notes)

Setup:

```sh
$ podman build . --tag nixbox

$ podman volume create nixbox
```

Run:

```sh
./nixbox
```

Add `nixbox` to your path: `ln -s $PWD/nixbox <somewhere on your path>/nixbox`

## Notes

### Podman vs Docker

I prefer podman becuase it doesn't run as root, but you can use docker instead by changing a single line in the `nixbox` script: `CONTAINER=podman` -> `CONTAINER=docker`.

### Images

To build the image, nixbox pulls the `nixos/nix` image which is pretty big (~1GB), so if you want to save space, you can delete the `nixos/nix` image after an initial run of `./nixbox`.

## Guide

Configuration can be edited in `./workspace/flake.nix` from inside or outside of the container. `/workspace/` is also the main mount where I put projects. `./homedir` is mounted to `/root` so you can also manage your various dotfiles there.

There are different profiles. By default, the `nixbox` script uses the `default` profile in `flake.nix`. There is an example `python` profile which you can run by specifying: `nixbox python`.

You can specify what programs each profile will have. There is a `common` variable containing `nix`, `cacert`, and `git` which is added to each profile, so each profile will have those programs. Additionally, you can see the `default` profile specifies `ripgrep` and `vim` while the `python` profile specifies `python3` and `uv`.
