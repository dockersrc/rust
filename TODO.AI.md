# TODO.AI.md

## Windows ARM64 (`aarch64-pc-windows-gnullvm`) fails to link in `casjaysdev/rust`

**Issue.** Building any Rust binary with the CLI and agent (`cargo zigbuild --release --target aarch64-pc-windows-gnullvm`, with the default `panic = "unwind"` that the claudemgr Rust templates require) fails at link time with unresolved `_Unwind_*` and `_GCC_specific_handler` symbols. Forcing `panic = "abort"` for the binary does not remove the references, because the prebuilt standard library for this target still needs the unwinder. The server, CLI and agent all hit it.

**Why it matters.** The claudemgr Rust templates (`rust/API.md`, `SERVER.md`, `HYBRID.md`, `APPLICATION.md`) dropped Windows ARM64 from the build matrix, the Makefile, the CI workflows (GitHub, GitLab, Jenkins), the release assets and the platform checklists until this is fixed. Rust is now 6 platforms: linux and darwin on amd64 and arm64, windows on amd64 only, freebsd on amd64.

**Fix to try (in this image).**
1. Add an unwind runtime for the gnullvm target to the image: llvm-mingw's `libunwind` (and the compiler-rt/libgcc pieces that provide `_GCC_specific_handler`), placed where zig's mingw sysroot or the `aarch64-pc-windows-gnullvm` rustc sysroot looks for `-lunwind`.
2. Check the link in a throwaway container named `{project_name}-XXXXXXXX` with `--rm`: build a hello-world crate, then a crate with a `panic!` caught by `std::panic::catch_unwind`, for `aarch64-pc-windows-gnullvm`; both must link and the panic must be caught (run it under `wine` or on a Windows ARM64 machine).
3. If a clean unwinder cannot be provided for gnullvm, switch the target to `aarch64-pc-windows-msvc` built with `cargo-xwin` (needs the Microsoft SDK/CRT download and acceptance of its license terms), and record the choice in the image's `AI.md`.

**When it is fixed.** Tell the claudemgr template maintainer: re-enable `aarch64-pc-windows-gnullvm` in `rust/*.md` (the Makefile `PLATFORMS` and target cases, the three CI providers, the release asset lists, the "7 platforms" checklists and the platform tables), then sync the templates to the Rust projects.
