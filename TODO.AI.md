# TODO

## macOS stub frameworks are untested on macOS

`rootfs/usr/local/share/macos-sdk` holds hand-generated `.tbd` stubs and the
`Dockerfile` sets `SDKROOT` to it. Both Apple targets link, but a link that
succeeds does not prove the binary loads.

- [ ] Run binaries using `whoami`, `sysinfo`, `hickory-resolver`, `rustls`
  and `sqlx` with `postgres` once on a real macOS runner (Intel and Apple
  silicon).
