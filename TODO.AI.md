# TODO

## macOS targets cannot link Apple frameworks

The image has `rustup` targets for `x86_64-apple-darwin` and `aarch64-apple-darwin`
and `cargo-zigbuild`, but the only Apple stub in it is Zig's
`/usr/lib/zig/libc/darwin/libSystem.tbd` (checked on the image built 2026-12-24).
Any crate that links a framework fails at the link step. The Rust templates
require both macOS targets from this image, so the image has to link them.

Which crates need what:

- `sqlx-postgres` → `whoami` → `objc2-system-configuration`: `SystemConfiguration`
  and `CoreFoundation`. Every server project has this; `whoami` has no feature
  that removes it.
- `sysinfo`: `CoreFoundation`, `IOKit`, and `OpenDirectory` in newer versions.
- `hickory-resolver` (system configuration): `SystemConfiguration`, `CoreFoundation`.
- `rustls-native-certs`, `rustls-platform-verifier`: `Security`, `CoreFoundation`.

Proposed fix (not tested yet):

- [ ] Ship our own minimal `.tbd` stubs for the frameworks above, one
  `{Name}.framework/{Name}.tbd` each, with the real install name
  (`/System/Library/Frameworks/{Name}.framework/Versions/A/{Name}`), both
  `x86_64-macos` and `arm64-macos` targets, and only the symbols the link
  reports as undefined. Write them by hand or generate them from the link
  errors: no file is copied from an Apple SDK, whose license does not allow
  redistribution.
- [ ] Put the framework search path on the two Apple targets in
  `$CARGO_HOME/config.toml` (`-C link-arg=-F{dir}`), so a project needs no setting.
- [ ] Verify both targets link a crate that uses `whoami`, `sysinfo`,
  `hickory-resolver` system configuration and `sqlx` with `postgres`, under the
  templates' release profile, and check the load commands with `llvm-otool -L`.
- [ ] Run the built binaries once on a real macOS runner: a link that succeeds
  does not prove the binary loads.
- [ ] Update the README macOS caveat ("Apple SDK not bundled") to say which
  frameworks are stubbed and that others still fail to link.
