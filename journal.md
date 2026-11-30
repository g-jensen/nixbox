# Journal

## 2026/11/30

### podman conmon Issue

#### Failure

```sh
$ podman run --rm docker.io/library/hello-world
[conmon:e]: Include journald in complication path to log to systemd journal
Error: conmon failed: exit status 1
```

#### Problem

`/usr/share/containers/container.conf.d/00-containers-arch.conf` specifies `log_driver = "journald"` but I didn't have `journald` installed.

#### Solution

Create file `~/.config/containers/containers.conf.d/99-logdriver.conf` with contents
```
[containers]
log_driver = "k8s-file"
```

#### Other Steps

At first, I tried creating `~/.config/containers/containers.conf` with the contents, but that didn't work.

#### Conclusion

My guess is that `00-containers-arch.conf` is evaluated first because of the `00` and `99-logdriver.conf` is evaluated later because of `99`. I don't know exactly what `"k8s-file"` means in practice or where the logs actually go now.
