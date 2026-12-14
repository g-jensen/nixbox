# 2026/11/30

## podman conmon Issue

### Failure

```sh
$ podman run --rm docker.io/library/hello-world
[conmon:e]: Include journald in complication path to log to systemd journal
Error: conmon failed: exit status 1
```

### Problem

`/usr/share/containers/container.conf.d/00-containers-arch.conf` specifies `log_driver = "journald"` but I didn't have `journald` installed.

### ClaudeSlop Solution

Create file `~/.config/containers/containers.conf.d/99-logdriver.conf` with contents
```
[containers]
log_driver = "k8s-file"
```

### Other Steps

At first, I tried creating `~/.config/containers/containers.conf` with the contents, but that didn't work.

### Conclusion

My guess is that `00-containers-arch.conf` is evaluated first because of the `00` and `99-logdriver.conf` is evaluated later because of `99`. I don't know exactly what `"k8s-file"` means in practice (something with k8s I guess) or where the logs actually go now; supposedly to some file.

## git Initialization

I setup a (local, for now) git repository to keep track of the nixbox environment. The goal of this specific repository is to only keep track of the configuration of the environment. Hence the only tracked files are `Dockerfile`, `journal.md`, `workspace/flake.nix`, and `workspace/flake.lock`. Actual projects in `workspace/` will have their own separate tracking.

# 2026/12/01

## Nix Shell

Originally I was using this command to run the dev environment:

```sh
podman run --rm -it \
-v "$PWD/workspace":/workspace:Z \
-v nixbox-nix:/nix \
-v nixbox-home:/root \
-w /workspace \
nixbox nix develop
```

but now I've switched to this:

```sh
podman run --rm -it \
-v "$PWD/workspace":/workspace:Z \
-v nixbox-nix:/nix \
-w /workspace \
nixbox nix develop --ignore-environment --keep HOME --keep TERM
```

which required me to add `nix` and `cacert` to the list of packages in `workspace/flake.nix`. This switch was inspired by the fact that Nix's profile system could be used inside of a container to install packages that would be available in the environment even after restarting the container, but not when doing a fresh install on a different computer. 
This is bad because this is the whole point of reproducible environments. Restarting a container should be functionally the same as installing the environment on a new computer. There is of course caveats to this, which is that the `nixbox-nix` volume is mounted as `/nix`, which persists between restarts, but this should really only be used for caching purposes. I also still like the idea of being able to try out programs in a container and then discard them later if they weren't useful. Otherwise, the entire environment would have to be rebuild for each restart, meaning every program is enumerated in `workspace/flake.nix`.

To achieve this, the new command no longer mounts `nixbox-home` as that could contain machine-specific configuration, and the `nix develop` command also includes `--ignore-environment` which ignores any inherited environment from the default shell environment of the container. This ensures that any programs added using the Nix's profile system will not be available in the Nix environment, even if they are installed in the `nixbox-nix` volume. Note that this doesn't stop untracked programs from being installed; rather, it simply stops them from being used, which is sufficient for reproducibility purposes.

Regarding the lack of a `nixbox-home` mount, in the future it may be useful to add a read-only git-tracked bind mount for `/root` (the home directory in the container). I can see this being especially useful for my personal dev environment, and less (however still) useful for agent environments. The mount would be read-only so that it isn't unexpectedly changed and then something in the environment breaks, and so that it is usable between multiple containers at the same time. And the mount would be git-tracked because the git repository containing the Dockerfile, nix files, etc. is essentally the environment definition. So if something is to be added to the environment, it must be tracked there.

## Compose

I was getting this error when trying to compose this environment:
```sh
$ podman compose -f compose.yaml up
>>>> Executing external compose provider "/usr/lib/docker/cli-plugins/docker-compose". Please see podman-compose(1) for how to disable this message. <<<<

failed to connect to the docker API at unix:///run/user/1001/podman/podman.sock; check if the path is correct and if the daemon is running: dial unix /run/user/1001/podman/podman.sock: connect: no such file or directory
Error: executing /usr/lib/docker/cli-plugins/docker-compose -f compose.yaml up: exit status 1
```

which I fixed by installing `podman-compose` and running that instead. I could've stopped there but instead I created `~/.config/containers/containers.conf` with contents
```
[engine]
compose_providers = ["podman-compose"]
```
which allowed me to run the original `podman compose` command instead.

## nixbox Bash Script

I wanted an easy way to run the `nixbox`, so I wrote a script like so:
```bash
#!/bin/bash

set -e
COMPOSE=$(dirname "$0")/compose.yaml
podman compose -f "$COMPOSE" up -d
podman compose -f "$COMPOSE" exec nixbox nix develop --ignore-environment --keep HOME --keep TERM
```

This way, if I run the script and the container isn't running, it starts it and enters, otherwise it only enters. This also meant that I had to change `compose.yaml` to sleep instead of entering a shell:
```
...
	  - nixbox-nix:/nix
	init: true
	command: sleep infinity
volumes:
...
```

This seemed to work even in other directories, so I made a symlink to it on my PATH:
```sh
ln -s $PWD/nixbox $HOME/.local/bin/nixbox
```

But this actually broke functionality in other directories, since `$(dirname "$0")` doesn't follow symlinks, so I add to use this ClaudeSlop function instead:

```bash
get_script_dir() {
    local src="$0"
    local dir
    while [ -L "$src" ]; do
        dir="$(cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd)"
        src="$(readlink "$src")"
        # a relative link target is relative to the link's own directory
        [[ "$src" != /* ]] && src="$dir/$src"
    done
    cd -P "$(dirname "$src")" >/dev/null 2>&1 && pwd
}
```

Lastly, I added `export PODMAN_COMPOSE_WARNING_LOGS=false` to stop some annoying logs from popping up when I ran `nixbox`.

## Package List

I've been using this ClaudeSlop command to list the packages available to me on my PATH inside the container:
```sh
echo "$PATH" | tr ':' '\n' | sed -E 's|/nix/store/[a-z0-9]+-||; s|/bin$||'
```

## .gitignore

I realized that my .gitignore file wasn't doing anything other than ignoring *everything*, so I just removed the superfluous lines. I want to ignore everything because I don't want random stuff from `workspace/` tracked, but I do want specific things (e.g. `workspace/flake.nix`) tracked. Now, if I want to track a file, I just `git add -f <file>`. Simple enough.

## homedir

Earlier today I noted that I might want to add a home directory bind mount to allow for configuration of the environment. That time has come. For now I just want a custom PS1 var to make my bash prompt look nice. This was simple enough to implement, I just created `homedir` and mounted that to `/root` in the container and then created `homedir/.bashrc` which sets the PS1 variable. I did check beforehand to make sure Nix puts me in a Bash shell by running `echo $SHELL`, and luckily my suspicion was correct.

I made sure to only add `homedir/.bashrc` to the git tracking because Nix also puts a bunch of cache in the home directory: another nice thing about git-ignoring all files by default.

Like I said previously, I'd probably remove this `homedir/` feature when I set this environment up for agents (to ensure pure reproducibility and plus, why would they need it?), but it's nice to have personally.

## Notes

* Check if `cacert` is really needed as a package.
* Allow the container to be restarted from the inside. This could be useful for agents that add something to the environment (`flake.nix`) and now need to restart their container to see the change. One way to do this is to inject a message into the Pi (my agent harness of choice) conversation after a restart which says something like "restart successful" which serves to continue the conversation where it ended.

# 2026/12/05

## Profiles

I recently added the ability to define profiles in `workspace/flake.nix` and run them with the `nixbox` script. In the flake file, you can see a `default` profile and a `python` profile. If you just run `$ nixbox`, it starts a shell with the `default` profile. If you run `$ nixbox python` it starts a shell with the `python` profile. The point of this is that I want to be able to copy my dev environment *definition* (just a few files) to different machines and run them without needed to download *every* package defined in the flake file. Now, for example, if I only want to work with Python on my desktop, and only with `vim` on my laptop, I can share the environment definition (this repo) between them while only having Python downloaded on my desktop and only having `vim` downloaded on my laptop. And if I ever decide I actually want to do my Python development on my laptop, I just run `nixbox python`. But I don't have to.

# 2026/12/14

## Reusing Images and Volumes

I was running into an issue where multiple versions of nixbox were each using their own images and volumes which was a big waste of space. This led me to specify an external image and volume so that they can be reused. My only worry is that asyncronous might 

