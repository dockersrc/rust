# CasjaysDev Docker Base Image Specification (dockersrc) - 0.0.202612301200

**Name**: {name}

**About this file:** This is the complete, authoritative specification for a CasjaysDev
Docker **base image** repository (`dockersrc/{name}`). It is a master template — copied
into a base image repo as that repo's `AI.md`. It is **permanent** — never delete it from
a repo that carries it.

**Note:** `{name}` in this file is a reference token, not setup-time replacement text. Its
value is always the repo directory basename (`basename "$PWD"`).

**Maintenance procedure:** The bootstrap/update runbook (regenerating files after upstream
template changes, creating new repos) is NOT in this file — it lives in the
`dockersrc-bootstrap` agent. This file defines the standards that procedure enforces.

---

# PART INDEX

| PART | Title |
|------|-------|
| 0 | Critical rules |
| 1 | Repository model & structure |
| 2 | Template system reference |
| 3 | Tooling — gen-dockerfile & gen-script |
| 4 | `.env.scripts` reference |
| 5 | Runtime system — setup scripts, entrypoint, init.d |
| 6 | README.md standard layout |
| 7 | CI/CD workflows |
| 8 | Verification & commit |
| 9 | Examples from real repos |

---

# PART 0: CRITICAL RULES

## Project scope and path base

This specification governs only the repository that contains this `AI.md`.
For a Git checkout, `{project_dir}` is the Git top-level from
`git rev-parse --show-toplevel`; without Git metadata, it is the directory
containing `AI.md`. Repository source files, generator inputs, and maintenance
checks stay inside that boundary unless the user names an external destination.

A path such as `../../myotherproject/repo` or `/usr/bin/myscript` outside
`{project_dir}` is not subject to this repository's layout, naming, contents, or
validation rules; a mismatch there is not a defect in this repo. Do not inspect,
edit, or reconcile an outside path solely to make it agree. Host and container
paths in Dockerfile or runtime contracts remain image behavior and do not extend
the repository's source scope.

## Repository Rename

**When the user says to rename the project or repository, or to move it to another organization, the AI changes everything in the files and on the remote, and never moves or renames the local directory.** Moving a directory out from under a running session or process breaks it, so only the user does that.

- **Change:** every reference the naming rules of this file say a rename changes, the remote repository's name or owner, the `origin` URL, and the repository description, website and topics
- **Record:** add an item to `TODO.AI.md` with the old and new organization and name, the current directory, the directory expected by the path pattern, and the `mv` command for the user
- **While the directory is still old:** the new names are current. Take them from `IDEA.md` and the `origin` URL, never from the directory name, and never change a new name back to match the directory
- **After the user moves it:** when the directory matches the recorded path, remove the item; the old names are history

## Repository Metadata

**The AI keeps the remote repository's description, website and topics true; the user never does this by hand. This is standing permission to edit these three fields without asking.**

| Field | Value |
|-------|-------|
| **Description** | One plain line saying what the project is and does, taken from what the image provides (its README). A placeholder (`repo for …`, the bare name) or an empty value is always replaced |
| **Website** | The official site, else the published documentation site (ReadTheDocs, then Pages), else empty; never guessed or derived from the name |
| **Topics** | A few lowercase tags: language, project type and main features |

- **When:** after the first push, whenever the source of a value changes, and whenever a placeholder or stale value is noticed
- **How:** the provider's CLI or API (GitHub: `gh repo edit` with `--description`, `--homepage`, `--add-topic`; `glab` and `tea` or their APIs elsewhere)
- **Visibility:** the AI never changes it unless the user specifically says so ("make the repo public", or similar wording)
- **Never:** change the name (except on a rename the user asks for, "Repository Rename"), default branch or any other setting; edit a repository the user does not own (forks and external contributions); put private or secret information in a value
- A provider that cannot be reached or refuses is reported, and does not block the work

## Org mapping

| System | Org | Example |
|--------|-----|---------|
| GitHub (source) | `dockersrc` | `https://github.com/dockersrc/{name}` |
| Docker Hub (push) | `casjaysdev` | `casjaysdev/{name}` |

`dockersrc` repos are **OS bases and toolchains** (alpine, debian, ubuntu, almalinux,
archlinux, web, xorg, go, rust, android). Application images live in the separate
`casjaysdevdocker` org and pull FROM these images — see the apps specification
(`CASJAYSDEVDOCKER.md`).

The Docker Hub push org is always `casjaysdev` regardless of where the repo is checked out.

## Path Checks

**Check the type, not just the name. This is the one place for the rules about what a path must be before it is used; other rules point here.**

| Expected | Test |
|----------|------|
| Directory, or a link to one | `test -d` |
| Regular file, or a link to one | `test -f` |
| Program to run | `test -f` and `test -x` |
| Socket, named pipe | `test -S`, `test -p` |
| Anything | `test -e` |
| Nothing | `! -e` and `! -L`: a broken link fails `-e` but still occupies the name |

- **Missing:** a directory or file that may be created is created, with its parent directories; anything required that cannot be created is an error naming the path
- **Wrong type:** an error that names the path, what was expected and what was found. It is never deleted, renamed or replaced to make it fit, with the one exception of "A file where a directory belongs"
- **Not expected:** where nothing should be there, something there is an error or is left alone, never overwritten
- **A check that fails for another reason** (permission denied, I/O error) is an error, not "missing"
- **Links** count as what they point to, except where another rule of this document says a link is not followed or not accepted; a link is never replaced by a real file or directory
- **Where another user or process could swap the path,** check what was actually opened (the handle), not only the name
- **In the image:** any directory under the app's own `/config` and `/data` paths is created by whatever script needs it (`mkdir -p`); being unable to create one on a writable volume is a bug in the image

**A file where a directory belongs.** It is deleted and the directory created, and only when every one of these is true:

- the path is, or is inside, the app's own `/config` and `/data` paths. Where it is does the deciding, not how it was named: a flag, variable or setting that points elsewhere never makes a file there deletable
- what is there is a regular file: not a link, not a socket, pipe or device
- the deletion is logged as a warning naming the path

In doubt, do not delete: report the wrong type. The reverse never applies: a directory where a file is expected is never deleted.

| Found where a directory is expected | Action |
|-------------------------------------|--------|
| `/config/{name}` is a regular file | Delete it, create the directory, log it |
| A configured directory set to `/etc/passwd`, or to any path outside `/config` and `/data` | **Do not delete.** Error naming the path |
| A link, at the app's own path, that points to a file | **Do not delete.** The link was made on purpose: error |

## Non-negotiable rules

1. **`AI.md` is permanent** — never delete it from the repo.
2. **Generated files are owned by the template system** — never hand-tune content that
   `gen-dockerfile` regenerates (see PART 1 ownership table); fix the upstream
   `gen-dockerfile` template instead, then regenerate.
3. **Hand-crafted files are owned by the repo** — `gen-dockerfile` must never overwrite
   app-specific init.d scripts, custom bin scripts, or a `05-custom.sh` with real content.
4. **Removed OCI labels stay removed** (PART 2) — never re-add `base.name`,
   `schema-version`, or duplicate `authors`/`source` entries.
5. **`image.url` is a browsable page** — `https://hub.docker.com/r/casjaysdev/{name}`.
   `docker.io` is only a registry pull host; it is never a label URL.
6. **`image.source` and `image.documentation` are the GitHub repo** —
   `https://github.com/dockersrc/{name}`.
7. **One variant, one file set** — every published version tag has its own
   `Dockerfile.{ver}`, `.env.scripts.{ver}`, and `.gitea/workflows/build.{ver}.yml`.
8. **Only `root/`, `tmp/`, and `usr/` may exist at `rootfs/` top level** (PART 1).
9. **Maintenance runs through the `dockersrc-bootstrap` agent** — do not improvise the
   update procedure from memory.
10. **Research uncertain external facts** — internet access is available and must be
    used to check current authoritative documentation, project sites, standards/RFCs,
    release notes, security advisories/CVEs, and other sources needed to verify a
    technical fact; ask only if a project-specific behavior choice remains undefined.
11. **Output streams and exit codes** — every script under `rootfs/` (setup, entrypoint,
   init.d, bin) writes errors, warnings and usage to stderr (`>&2`) and requested output to
   stdout, and every non-zero exit has a one-line reason on stderr. Exit codes: `0` success,
   `1` general error, `2` usage, `69` unavailable (unsupported arch or OS, missing tool,
   download failed), `75` temporary failure, `77` permission denied, `78` invalid
   configuration (sysexits.h for `65`-`78`); `__script_exit N` takes the same codes.
12. **Truthy/falsey:** Booleans are never hardcoded: every value or reply is read with `__is_true` / `__is_false`, never compared with a literal `yes`, `no`, `1`, `0`, `true`, `false` or `on`. Empty or unset takes the default. `ask` is neither: it means prompt the user and read the reply with the same helpers (an empty reply takes the default, anything else unrecognized asks again; with no TTY the default applies).

```bash
# The one list of boolean words
__is_true() {
  case "$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')" in
  1|y|t|yes|true|on|ok|okay|enable|enabled|yep|yup|\
  yeah|ja|aye|si|oui|da|hai|affirmative|accept|allow|grant|agree|\
  approve|confirm|permit|include|active|sure|totally|always) return 0 ;;
  *) return 1 ;;
  esac
}
__is_false() {
  case "$(printf '%s' "${1:-}" | tr '[:upper:]' '[:lower:]')" in
  0|n|f|no|false|off|disable|disabled|nope|nah|nay|nee|\
  nix|nein|non|niet|iie|lie|negative|reject|block|revoke|deny|disagree|\
  decline|cancel|forbid|exclude|inactive|noway|never|none) return 0 ;;
  *) return 1 ;;
  esac
}
```

---

# PART 1: REPOSITORY MODEL & STRUCTURE

## What a base image repo is

A `dockersrc/{name}` repo builds one image family from upstream official distro images
(never from `casjaysdev/*` — base repos ARE the `casjaysdev/*` images). OS repos publish
one variant per supported release; toolchain repos (go, rust, android) publish `latest`
plus whatever the toolchain needs.

## Standard tree

```
{name}/
├── AI.md                          # This specification (permanent)
├── Dockerfile                     # [generated] latest/default variant
├── Dockerfile.{ver}               # [generated] one per version variant (OS repos)
├── .dockerignore                  # [generated]
├── .env.scripts                   # [generated] build config for the default variant
├── .env.scripts.{ver}             # [generated] one per version variant
├── .gitattributes                 # [generated]
├── .gitea/workflows/
│   ├── build.yml                  # [generated] gen-dockerfile actions — default variant
│   └── build.{ver}.yml            # [generated] one per version variant
├── .gitignore                     # [generated]
├── LICENSE.md                     # License (WTFPL)
├── README.md                      # [generated] standard layout (PART 6)
└── rootfs/                        # Container filesystem overlay
    ├── root/docker/setup/         # [generated*] build-time setup scripts 00–07
    ├── tmp/                       # staged files installed at build time (optional)
    └── usr/local/
        ├── bin/                   # [generated*] entrypoint.sh, pkmgr, symlink, copy,
        │                          #   healthcheck + [hand-crafted] repo-specific scripts
        └── etc/docker/
            ├── functions/
            │   ├── entrypoint.sh  # [generated] entrypoint function library
            │   └── *.sh           # [hand-crafted] image-wide code, __entrypoint_local (optional)
            └── init.d/            # [hand-crafted] runtime init scripts (one per service)
```

`[generated]` — safe to regenerate; local edits will be lost.
`[generated*]` — regenerated from the template, EXCEPT files carrying repo-specific
content (`05-custom.sh` with a real body, extra bin scripts) — those follow the
hand-crafted rules in PART 5.
`[hand-crafted]` — never overwritten by the template system.

## rootfs top-level policy

The only valid directories at the `rootfs/` root are `root/`, `tmp/`, and `usr/`.
Anything else is a leftover from old patterns. Migration map:

| Old rootfs path | Correct rootfs path |
|-----------------|---------------------|
| `rootfs/etc/{path}` | `rootfs/tmp/etc/{path}` |
| `rootfs/config/{path}` | `rootfs/tmp/etc/{path}` |
| `rootfs/data/{path}` | `rootfs/tmp/var/{path}` |
| `rootfs/var/{path}` | `rootfs/tmp/var/{path}` |
| `rootfs/opt/{path}` | `rootfs/tmp/opt/{path}` |
| `rootfs/share/{path}` | `rootfs/usr/local/share/{path}` |

`rootfs/usr/local/share/template-files/` is retired — the `DEFAULT_TEMPLATE_DIR`,
`DEFAULT_FILE_DIR`, `DEFAULT_DATA_DIR`, and `DEFAULT_CONF_DIR` variables were removed
from the template system; the entrypoint installs staged files from `rootfs/tmp/etc/`
at container start instead.

## Variant detection

A repo is a **base** repo when `Dockerfile.*` variant files exist:

```bash
if find . -maxdepth 1 -name 'Dockerfile.*' -type f | grep -q -- .; then
  REPO_TYPE="base"
else
  REPO_TYPE="app"
fi
```

---

A repo that must differ (for example `dockersrc/database`, which runs database services on an Ubuntu base) records the difference in its own `SPEC.md`, which overrides this file for that repo only.

# PART 2: TEMPLATE SYSTEM REFERENCE

Templates ship with `gen-dockerfile`, installed at
`/usr/local/share/CasjaysDev/scripts/templates/dockerfiles/`
(`$CASJAYSDEVDIR/templates/dockerfiles/` in a dev checkout). To inspect what the current
templates produce, generate a fresh reference tree in a temp dir:

```bash
gen-dockerfile /tmp/gen-dockerfile/{org}/{repo} {distro}
```

See `gen-dockerfile --help` for supported distros/types. Keep this PART in sync whenever
the templates change.

## Template inventory

| Template | Final stage | Init / PID 1 | Base OS |
|----------|-------------|--------------|---------|
| `alpinelinux.template` (`alpine`) | `scratch.template` | tini | Alpine |
| `debian.template` | `scratch.template` | tini | Debian |
| `ubuntu.template` | `scratch.template` | tini | Ubuntu |
| `almalinux.template` (`rhel`) | `scratch.template` | tini | AlmaLinux |
| `archlinux.template` | `scratch.template` | tini | Arch Linux (multi-arch note below) |
| `web.template` | `systemd.template` | `/sbin/init` | Debian |
| `xorg.template` | `systemd.template` | `/sbin/init` | Debian |

## Final-stage templates

`scratch.template` — all non-GUI templates.
- `ENTRYPOINT [ "tini", "-p", "SIGTERM","--", "/usr/local/bin/entrypoint.sh" ]`
- `STOPSIGNAL SIGRTMIN+3`

`systemd.template` — `web` and `xorg` (systemd is PID 1; tini is redundant).
- `ENTRYPOINT [ "/sbin/init" ]`
- `STOPSIGNAL SIGRTMIN+3`
- No `tini_provider` stage, no `COPY --from=tini_provider` line.

The `.env.scripts` variables `ENV_ENTRYPOINT`, `ENV_HEALTHCHECK` (JSON arrays) and `ENV_STOPSIGNAL` override the final stage's `ENTRYPOINT`, the `HEALTHCHECK` command and `STOPSIGNAL`; empty keeps the template default. A repo that needs a different value sets it there, never by editing the generated `Dockerfile`, because regeneration drops a hand edit. The default healthcheck is `[ "/usr/local/bin/entrypoint.sh", "healthcheck" ]` with `--start-period=10m --interval=5m --timeout=15s`.

Both are identical apart from the default `ENTRYPOINT`. OCI labels, `ENV HOSTNAME`, and
`EXPOSE`/`HEALTHCHECK` are the same in both. Neither declares `VOLUME` — `dockersrc`
images are toolchain/distro base images, not persistent services, so there is no
`/config`/`/data` (or any other) mount point to reserve (see "Volumes" below).

## OCI label standard

Both final-stage templates emit these labels (no others):

```
LABEL maintainer="${GEN_DOCKERFILE_MAINTAINER}"
LABEL org.opencontainers.image.vendor="${GEN_DOCKERFILE_VENDOR:-CasjaysDev}"
LABEL org.opencontainers.image.authors="${GEN_DOCKERFILE_AUTHOR:-CasjaysDev}"
LABEL org.opencontainers.image.licenses="${LICENSE}"
LABEL org.opencontainers.image.title="${IMAGE_NAME}"
LABEL org.opencontainers.image.description="Containerized version of ${IMAGE_NAME}"
LABEL org.opencontainers.image.created="${BUILD_DATE}"
LABEL org.opencontainers.image.version="${BUILD_VERSION}"
LABEL org.opencontainers.image.revision="${GIT_COMMIT}"
LABEL org.opencontainers.image.url="${GEN_DOCKERFILE_HUB_REPO}"
LABEL org.opencontainers.image.source="${GEN_DOCKERFILE_GIT_REPO}"
LABEL org.opencontainers.image.documentation="${GEN_DOCKERFILE_GIT_REPO}"
LABEL org.opencontainers.image.vcs-type="Git"
LABEL com.github.containers.toolbox="false"
```

Shell-expanded values (no `\`) are evaluated at template-render time by `gen-dockerfile`.
Dollar-escaped values (`\${...}`) become literal Docker `ARG`/`ENV` references in the
generated `Dockerfile`.

Resolved values for a `dockersrc` repo pushing to Docker Hub:

| Label | Value |
|-------|-------|
| `url` | `https://hub.docker.com/r/casjaysdev/{name}` — browsable Hub page; `gen-dockerfile` derives it from the registry host (`docker.io` → `hub.docker.com/r/`) |
| `source` | `https://github.com/dockersrc/{name}` |
| `documentation` | `https://github.com/dockersrc/{name}` |

Removed labels (never re-add):
- `org.opencontainers.image.base.name` — belongs on the base image, not this image
- `org.opencontainers.image.schema-version` — non-spec; redundant with `version`
- Any duplicate `authors` or `source` entries

## HOSTNAME convention

All templates set `ENV HOSTNAME="casjaysdevdocker-${IMAGE_NAME}"` in every stage that
declares it. The prefix is always `casjaysdevdocker-`, never `casjaysdev-`.

## `GEN_DOCKERFILE_APP_DIR` and pull URL logic

`GEN_DOCKERFILE_APP_DIR` is auto-detected by `gen-dockerfile` from the parent directory
of `$PWD` (the org the checkout lives in):

```bash
GEN_DOCKERFILE_APP_DIR="${GEN_DOCKERFILE_APP_DIR:-$(basename -- "$(dirname -- "$PWD")")}"
```

It selects the `GEN_DOCKER_SPECIFY_IMAGE_SOURCE_*` defaults:

- `casjaysdevdocker/*` repos → `FROM casjaysdev/<distro>:latest` (pre-built, multi-arch)
- `dockersrc/*` and all other orgs → `FROM <distro>:latest` (upstream official images)

Base repos always pull upstream — a base image never builds FROM itself. Override by
exporting `GEN_DOCKERFILE_APP_DIR` before calling `gen-dockerfile`.

## Arch Linux multi-arch (`archlinux.template`)

When building the base image (`GEN_DOCKERFILE_APP_DIR != "casjaysdevdocker"`), the
template emits a three-stage FROM for `linux/amd64` + `linux/arm64`:

```dockerfile
ARG TARGETARCH
ARG TARGETPLATFORM
FROM --platform=${TARGETPLATFORM} archlinux:latest AS base-amd64
FROM --platform=${TARGETPLATFORM} lopsided/archlinux-arm64v8:latest AS base-arm64
FROM base-${TARGETARCH} AS build
```

App repos pull `casjaysdev/archlinux`, a multi-arch manifest, so a single
`FROM ${PULL_URL}:${DISTRO_VERSION} AS build` suffices there.

## `web.template` packages

systemd + noVNC stack in the build stage:

```
systemd systemd-sysv dbus dbus-x11 procps
tigervnc-standalone-server novnc openbox xdotool
```

Default ports: `SERVICE_PORT="5800"`, `EXPOSE_PORTS="5800 5900"`.

## `xorg.template` packages

systemd + Xorg stack in the build stage:

```
systemd systemd-sysv dbus dbus-x11 procps
xserver-xorg x11-xserver-utils xinit
```

## `debian.template` / `ubuntu.template` — RUN continuation

The first `RUN` block must have `; \` after the `echo` line so
`export DEBIAN_FRONTEND=noninteractive` executes before `apt-get`:

```dockerfile
RUN set -e; \
  echo "Updating the system"; \
  export DEBIAN_FRONTEND=noninteractive; \
  apt-get update && apt-get upgrade -y && apt-get dist-upgrade -y
```

Without the `; \` the export is a no-op and `apt-get` may prompt interactively.

## Scripted package installation

Package installation must be unattended and use the documented noninteractive
behavior of the package manager provided by the target image. Verify the exact
option for that manager and version. Common examples are:

| Manager | Install command |
|---------|-----------------|
| Debian or Ubuntu | `DEBIAN_FRONTEND=noninteractive apt-get -y install {packages}` |
| DNF | `dnf -y install {packages}` |
| YUM | `yum -y install {packages}` |
| Arch Linux | `pacman --noconfirm -S --needed {packages}` |
| Alpine | `apk add --no-cache {packages}` |

Keep `DEBIAN_FRONTEND=noninteractive` scoped to the package-install command or
build `RUN`; do not make it a runtime image `ENV`. Debian packages that need a
non-default answer must have that answer preseeded with `debconf-set-selections`
before installation. `dconf` is a separate settings database and does not replace
Debian `debconf`.

Alpine `apk` is noninteractive by default. If the image has `/etc/apk/interactive`
and that enables prompts, use the noninteractive option supported by that apk
version; current apk uses `--interactive=no`.

Noninteractive options do not prevent every package manager from creating
configuration backup or replacement files. No package-created backup or
replacement file may remain in the source tree or final image. Examples include
`.rpmnew`, `.rpmsave`, `.rpmorig`, `.dpkg-new`, `.dpkg-old`, `.dpkg-dist`,
`.dpkg-bak`, `.ucf-new`, `.ucf-old`, `.ucf-dist`, `.pacnew`, `.pacsave`,
`.pacorig`, and `.apk-new`; this list is not exhaustive. Keep desired package
configuration in repository-owned source files and avoid editing package-owned
configuration before a package transaction. If a transaction creates any such
file, inspect it, merge required settings into the repository-owned
configuration, validate the result, then remove the temporary file. Checks must
fail if any package-created backup or replacement file remains, not only the
named examples; never delete one blindly.

## Template resolution order

1. `$GEN_DOCKERFILE_CONFIG_DIR/templates/<name>.template` (user override)
2. `/usr/local/share/CasjaysDev/scripts/templates/dockerfiles/<name>.template`
   (installed; `$CASJAYSDEVDIR/templates/dockerfiles/` in a dev checkout)

`template_options.source` is sourced after `__set_variables`, allowing template-specific
variable overrides.

---

# PART 3: TOOLING — gen-dockerfile & gen-script

## `gen-dockerfile`

```
Usage: gen-dockerfile [options] [dir] [template] [repo-name] [git-repo-url]
```

| Flag | Meaning |
|------|---------|
| `--update` | Rewrite `.env.scripts` (add/drop vars against the current template) and update ARG/LABEL lines in every `Dockerfile`/`Dockerfile.*`. Touches no other file. |
| `--nogit` | Do not init or commit a git repo — required inside an existing repo. |
| `--dir PATH` | Operate on / write output to PATH instead of `$PWD`. |
| `--template NAME` | Template to use (`alpine`, `debian`, `ubuntu`, `rhel`, `archlinux`, `scratch`, `web`, `xorg`). Defaults to `alpine`. |
| `--repo NAME` | Registry repo name (image basename). Defaults to the directory name. Scoped like `--org`: `git:NAME` or `git NAME` sets the Git URL's repository, `reg:NAME` or `reg NAME` the registry's; a bare value sets the registry side only. |
| `--org NAME` | Registry owner / GitHub org (`--user` is an alias). Scope it to one side with a `git:` or `reg:` prefix, or pass `git` or `reg` as a separate argument (`--org git:NAME`, `--org git NAME`); a bare value sets the registry side only and the Git side keeps the git remote or the default. |
| `--registry URL` | Registry provider URL (e.g. `https://docker.io`). |
| `--tag VERSION` | Image version tag (default `latest`). |
| `--add-tags TAGS` | Comma-separated additional tags (`USE_DATE` = auto date tag). |
| `--distro-name IMG` | Base image pull URL (overrides `ENV_PULL_URL`). |
| `--distro-version T` | Base image tag (overrides `ENV_DISTRO_TAG`). |
| `--startup FILE` | Generate an init.d service script at `rootfs/usr/local/etc/docker/init.d/FILE` via `gen-script other/start-service`. |
| `--dockerfile` | Regenerate the Dockerfile only. |
| `--force` | Overwrite existing files without prompting. |

Resolution order when a value is not given by a flag: flags → git remote → project dirs →
defaults.

Special subcommand — `gen-dockerfile actions` writes `.gitea/workflows/build.yml`
(`build.{ver}.yml` for versioned tags) from the existing `Dockerfile` (PART 7).

Base repos update `Dockerfile` AND every `Dockerfile.*` variant on `--update`; the
matching `.env.scripts.{ver}` files carry per-variant values.

## `gen-script`

```
Usage: gen-script [options] [template] [filename]
```

| Flag / env var | Meaning |
|----------------|---------|
| `--dir PATH` | Write the generated file to `PATH/filename`. |
| `-n` / `--name VALUE` | Service name substituted into the template — fills `REPLACE_SERVICE_NAME` in `other/start-service`, pre-populating `SERVICE_NAME=` without a sed step. |
| `GEN_SCRIPT_OVERWRITE="Y"` | Overwrite the output without prompting (default `"A"` = ask). Required when the target exists, even with `GEN_SCRIPT_EDITFILE="N"`. |
| `GEN_SCRIPT_EDITFILE="N"` | Suppress the interactive editor after generation. `-e`/`--no` sets BOTH this AND `GEN_SCRIPT_OVERWRITE="Y"`; the env var alone does not. |
| `other/start-service` | Template path — positional arg 1, slash-joined words, matching the `@@Template` header. |
| `filename` | Output basename — positional arg 2, combined with `--dir`. |

Other flags: `-k`/`--keep` (never overwrite), `--replace` (new header replaces old),
`-d`/`--desc` (header description), `-p`/`--prev` (copy header metadata from a file).

---

# PART 4: `.env.scripts` REFERENCE

Generated at the repo root; sourced by `gen-dockerfile` and by CI at build time. Base
repos carry one per variant (`.env.scripts` + `.env.scripts.{ver}`). It is a pure
`KEY="value"` file — no logic.

## Dockerfile build arguments

`IMAGE_NAME`, `IMAGE_REPO`, `IMAGE_VERSION`, `CONTAINER_VERSION`,
`BUILD_DATE`, `BUILD_VERSION`, `PULL_URL`, `DISTRO_VERSION`,
`LANGUAGE`, `TIMEZONE`, `TZ`, `USER`, `LICENSE`, `WWW_ROOT_DIR`,
`PATH`, `SHELL_OPTS`, `SERVICE_PORT`, `EXPOSE_PORTS`, `PHP_VERSION`,
`PHP_SERVER`, `NODE_VERSION`, `NODE_MANAGER`, `PACK_LIST`

Image `ENV`: `ENV`, `SHELL`, `PATH`, `TZ`, `TIMEZONE`, `LANG`, `TERM`,
`HOSTNAME`.

## Variables

| Variable | Purpose |
|----------|---------|
| `ENV_DOCKERFILE` | Dockerfile the variant builds (`Dockerfile` or `Dockerfile.{ver}`) |
| `ENV_REGISTRY_REPO` | Image name in the registry (`{name}`) |
| `ENV_REGISTRY_ORG` | Registry namespace — `casjaysdev` for base repos |
| `ENV_REGISTRY_URL` | Registry base URL (`https://docker.io`) — pull/push host, never a label URL |
| `ENV_REGISTRY_PUSH` | Full push path `org/repo` (`casjaysdev/{name}`) |
| `ENV_ADD_IMAGE_PUSH` | Extra push destinations |
| `ENV_GIT_REPO_URL` | Full Git repo URL — `https://github.com/dockersrc/{name}`; feeds the `source`/`documentation` labels, so a wrong value here regresses labels on regeneration |
| `ENV_USE_TEMPLATE` | Template name (`alpine`, `debian`, …) |
| `ENV_PULL_URL` | Base image to pull FROM |
| `ENV_DISTRO_TAG` | Tag for the pull image |
| `ENV_IMAGE_TAG` | Default image tag (`latest`, or the variant version) |
| `ENV_ADD_TAGS` | Additional comma-separated tags; `USE_DATE` auto-generates a date tag |
| `ENV_PACKAGES` | Space-separated package list |
| `ENV_ENTRYPOINT` | Final-stage `ENTRYPOINT` as a JSON array; empty keeps the template default |
| `ENV_HEALTHCHECK` | `HEALTHCHECK` command as a JSON array; empty keeps the default |
| `ENV_STOPSIGNAL` | `STOPSIGNAL`; empty keeps `SIGRTMIN+3` |
| `ENV_VENDOR` / `ENV_AUTHOR` / `ENV_MAINTAINER` | Label metadata |
| `SERVICE_PORT` | Primary exposed port (empty for pure base images) |
| `EXPOSE_PORTS` | Additional exposed ports |
| `LANG_VERSION` | Language runtime version (toolchain repos) |
| `PHP_VERSION` / `NODE_VERSION` / `NODE_MANAGER` | Runtime versions (`system` default) |
| `WWW_ROOT_DIR` | Web root (`/usr/local/share/httpd/default`) |
| `DOCKER_ENTYPOINT_PORTS_WEB` / `DOCKER_ENTYPOINT_PORTS_SRV` | Ports passed to the entrypoint |
| `DOCKER_ENTYPOINT_HEALTH_APPS` / `DOCKER_ENTYPOINT_HEALTH_ENDPOINTS` | Healthcheck targets |

### Toolchain image display packages

The `dockersrc/go`, `dockersrc/rust` and `dockersrc/blood` images carry a virtual
display for GUI tests, listed in `.env.scripts` `ENV_PACKAGES` and the Dockerfile
`PACK_LIST`: `xvfb xdotool imagemagick sway grim`, plus software rendering and a
font (Alpine: `mesa-dri-gallium mesa-vulkan-swrast ttf-dejavu`; Debian:
`libgl1-mesa-dri mesa-vulkan-drivers fonts-dejavu-core`). Keep the README
`Included tools` text aligned.

### Go and Rust toolchain image packages

The `dockersrc/go` and `dockersrc/rust` images include Alpine packages
`yq-go` and `actionlint` in `.env.scripts` `ENV_PACKAGES` and the Dockerfile
`PACK_LIST`; they provide the `yq` and `actionlint` commands. These are package
list entries, not new runtime Docker `ENV` keys. Keep the package names aligned
with both images' README `Included tools` tables. This inventory is specific to
those two toolchain images; other base images use their own `ENV_PACKAGES` and
package sources.

## Legacy variable auto-migration

`gen-dockerfile` calls `__migrate_env_script` on every run, renaming old variables:

| Old name | Current name |
|----------|-------------|
| `ENV_IMAGE_NAME` | `ENV_REGISTRY_REPO` |
| `ENV_IMAGE_PUSH` | `ENV_REGISTRY_PUSH` |
| `ENV_HUB_BASE` | `ENV_REGISTRY_URL` |
| `ENV_ORG_NAME` | `ENV_REGISTRY_ORG` |

Never use the old names in new files. Retired variables that must not reappear anywhere:
`DEFAULT_TEMPLATE_DIR`, `DEFAULT_FILE_DIR`, `DEFAULT_DATA_DIR`, `DEFAULT_CONF_DIR`.

---

# PART 5: RUNTIME SYSTEM — SETUP SCRIPTS, ENTRYPOINT, INIT.D

## Build-time setup scripts (`rootfs/root/docker/setup/`)

Run in order inside the build stage:

| Script | Role |
|--------|------|
| `00-init.sh` | Initialize base directory structure and environment |
| `01-system.sh` | Repos, locales, timezone, system settings |
| `02-packages.sh` | App-specific packages, package managers, language runtimes |
| `03-files.sh` | Install staged files (`rootfs/tmp/etc/*` → `/etc/*`), permissions, symlinks |
| `04-users.sh` | Create service users/groups |
| `05-custom.sh` | Application/toolchain-specific install logic |
| `06-post.sh` | Post-install configuration |
| `07-cleanup.sh` | Remove build deps, caches, temp files |

**`05-custom.sh` ownership:** the upstream template ships an empty stub. Any repo whose
`05-custom.sh` has a real body (e.g. a toolchain repo's install logic) owns that content —
it exists only in the repo's git history, never in the template. On regeneration, keep the
existing body and pull forward only boilerplate (version-stamp header, `set` line,
shellcheck-disable line). The same rule applies to any other `0*.sh` found to contain real
logic beyond the stub.

## Entrypoint flow

```
entrypoint.sh (PID 1 is tini, or the image's own init when ENV_ENTRYPOINT replaces it)
├─ Load /usr/local/etc/docker/functions/entrypoint.sh, then every other *.sh beside it
├─ Source env in the order of "Where to set variables" (/config/env/*.sh last)
├─ Seed /config and /data on first run
├─ __entrypoint_local hook (service start only)
├─ __start_init_scripts — source every init.d/*.sh in sort order
├─ Supervise the services (ENTRYPOINT_STOP_SERVICES, ENTRYPOINT_EXIT_ON_SERVICE_EXIT)
├─ Handle `healthcheck` command
└─ Execute main application
```

A command given to the container (`sh`, `bash`, `exec ...`, any program) is run with `exec`, so its exit status is the container's.
`ENTRYPOINT_MESSAGE=no` silences the startup lines; an image whose output is captured exports it from `/usr/local/etc/docker/functions/{name}.sh`.

`rootfs/usr/local/bin/` generated set: `entrypoint.sh`, `pkmgr`, `symlink`, `copy`,
`healthcheck`. `pkmgr` wraps the native package manager (`apk`, `apt-get`, `dnf`,
`pacman`) behind `pkmgr update|install|remove|clean`.

### Where to set variables, in load order

1. `docker run -e` / compose `environment`
2. `entrypoint.sh` sets its defaults
3. `__set_env_defaults` fills what is still unset
4. `/config/env/*.sh` — user files, read last, so they win
5. `/config/env/{APPNAME}.sh` and `{APPNAME}.local.sh` — one service

Image-wide code and the `__entrypoint_local` hook go in
`/usr/local/etc/docker/functions/*.sh` (read by the entrypoint and the service scripts).
There are no generic env files; do not add them back.

`/root/env.sh` and `/usr/local/etc/docker/env/` are removed: never create either. A repo that still writes `/root/env.sh` moves those settings the same way. A repo that still has `rootfs/usr/local/etc/docker/env/` moves each setting into `functions/{name}.sh` as `export VAR="${VAR:-value}"` (read by the entrypoint and the service scripts) and deletes the directory.

## Runtime environment variables

`{APPNAME}` is the service name; a dash means the default is empty. A variable is added or renamed in the generator templates first, then here.

### When to use which variable

Set a value where its scope is: `docker run -e` or compose `environment` for one container, `functions/{name}.sh` for every container of the image (as `export VAR="${VAR:-value}"`, so the user's value still wins), the variable block of the `init.d` script for one service, and `/config/env/*.sh` for a user's persistent override.

| When you need to | Use | Example |
|------------------|-----|---------|
| Keep captured command output clean | `ENTRYPOINT_MESSAGE` | `-e ENTRYPOINT_MESSAGE=no` on a build or report container |
| See service failures in `docker logs` | `ENTRYPOINT_STREAM_LOGS` | `errors` for a daemon image, `all` for a CI database |
| Fail a CI job when a service dies | `ENTRYPOINT_STOP_SERVICES`, `ENTRYPOINT_EXIT_ON_SERVICE_EXIT` | both `yes` |
| Give slow services time to shut down | `ENTRYPOINT_STOP_TIMEOUT` | `30` for a database |
| Turn one bundled service off | `{APPNAME}_ENABLED` | `-e NGINX_ENABLED=no` |
| Prepare `/config` without starting services | `CONTAINER_INIT` | `yes` on a first-run setup job |
| Debug the start scripts | `DEBUGGER` | `-e DEBUGGER=on` |
| Set the zone and public name | `TZ`, `SERVER_NAME`, the `--hostname` flag | `-e TZ=Europe/London --hostname app.example.com` |
| Own mounted files as the host user | `PUID`, `PGID` | `-e PUID=1000 -e PGID=1000` |
| Set a known login instead of a random one | `{APPNAME}_USER_NAME`, `{APPNAME}_USER_PASS_WORD` (root: `{APPNAME}_ROOT_*`) | from a compose `.env` file kept out of git |
| Publish on another port or add one | `PORT`, `ENV_PORTS` | `PORT=8080`, `ENV_PORTS="8443"` |
| Serve a site from git | `CONTAINER_WEB_SERVER_WWW_REPO` | a repo URL; the web root contents are replaced |
| Point the healthcheck at the app | `HEALTH_ENDPOINTS` | set it in the image's `entrypoint.sh`: `-e` is overwritten |
| Deploy a project into the web root | `IMPORT_FROM_GIT` | an `https` git URL: cloned when the root is empty, pulled on later starts |
| Repeat a `backup` command | `BACKUP_RUN_CRON`, `BACKUP_MAX_DAYS` | every `24` hours, keep `7` days |
| Serve HTTPS with your own certificate | `SSL_ENABLED`, `SSL_CERT`, `SSL_KEY` | mount both files under `/config/ssl` |
| Request a public certificate | `CERT_BOT_ENABLED`, `CERT_BOT_MAIL`, `CERTBOT_DOMAINS` | `true`, an admin address, `app.example.com` |
| Stop config detection for software the image lacks | `*_CONFIG_FILE`, `PHP_INI_DIR` | `export NGINX_CONFIG_FILE="${NGINX_CONFIG_FILE:-none}"` |
| Create an application database on first run | `ENV_DATABASE_USER`, `ENV_DATABASE_PASSWORD`, `DATABASE_CREATE` | user, secret and database name |
| Use an engine's own official settings | `MARIADB_*`, `POSTGRES_*`, `MONGO_INITDB_*` | `-e POSTGRES_PASSWORD=...` |

### Entrypoint behavior

- `ENTRYPOINT_MESSAGE` (`yes`) — show startup messages
- `ENTRYPOINT_STREAM_LOGS` (`no`) — `yes`: monitor follows
  `/data/logs/*/*.log`; `errors`: service stderr also reaches the
  container log; `all`: stdout and stderr reach the container log
- `ENTRYPOINT_STOP_SERVICES` (`no`) — `yes`: stop services cleanly on
  container stop or failed start
- `ENTRYPOINT_EXIT_ON_SERVICE_EXIT` (`no`) — `yes`: stop the container
  when a daemon service exits
- `ENTRYPOINT_STOP_TIMEOUT` (`8`) — seconds to wait for services
- `EXIT_ON_SERVICE_FAILURE` (`true`) — exit when two or more services
  fail to start
- `SERVICE_MONITOR_INTERVAL` (`60`) — seconds between process checks
- `SERVICE_FAILURE_THRESHOLD` (`3`) — missing processes that end the
  container
- `SERVICES_LIST` / `PROCS_LIST` — processes to monitor; `PROCS_LIST`
  replaces `SERVICES_LIST`
- `START_SERVICES` (`yes`) — set to `no` once the PID file exists
- `SKIP_SERVICE_START` (`no`) — set by the entrypoint for commands that
  must not start services
- `CONTAINER_INIT` (`no`) — `yes`: initialize without running services
- `{APPNAME}_ENABLED` — any value other than `yes` disables the service
- `DEBUGGER` — `on` enables tracing, as does `/config/.debug`
- `DEBUGGER_OPTIONS` — extra `set` flags

The toolchain images (`go`, `rust`, `android`) default `ENTRYPOINT_STREAM_LOGS` to `errors` in `functions/local.sh`, so only error output of a service reaches the container log:

```bash
export ENTRYPOINT_STREAM_LOGS="${ENTRYPOINT_STREAM_LOGS:-errors}"
```

### Container identity and system

- `CONTAINER_NAME` / `ENV_CONTAINER_NAME`
- `HOSTNAME`, `DOMAINNAME` — read from the system at start; set them with `--hostname`, not `-e`
- `SERVER_HOSTNAME`
- `FULL_DOMAIN_NAME` (`DOMAINNAME`, else `HOSTNAME`)
- `SERVER_NAME` — name passed to services
- `EMAIL_DOMAIN` (`DOMAINNAME`, else `HOSTNAME`)
- `EMAIL_RELAY` (–)
- `SERVER_ADMIN` (`root@EMAIL_DOMAIN`)
- `TZ`, `TIMEZONE` (`America/New_York`)
- `LANG` (`C.UTF-8` if unset); `LC_ALL` follows it
- `CONTAINER_IP4_ADDRESS`, `CONTAINER_IP6_ADDRESS` — detected
- `CUSTOM_DNS` — `yes` keeps your `/etc/resolv.conf`
- `UPDATE_FILE_HOSTS`, `UPDATE_FILE_RESOLV`, `UPDATE_FILE_TZ` — set by
  the entrypoint to allow those system file updates
- `DOCKER_HOST` (`unix://var/run/docker.sock`)

### Users and permissions

- `PUID`, `PGID` — override `SERVICE_USER` / `SERVICE_GROUP`
- `SERVICE_USER`, `SERVICE_GROUP` (–)
- `SERVICE_UID`, `SERVICE_GID` (`0` in entrypoint and services)
- `USER_UID`, `USER_GID` — fallback ids when creating a user
- `RUNAS_USER` (`root`)
- `USER` (`root`)

### Account credentials

- `{APPNAME}_ROOT_USER_NAME`, `{APPNAME}_ROOT_PASS_WORD`
- `{APPNAME}_USER_NAME`, `{APPNAME}_USER_PASS_WORD`
- `RANDOM_PASS_ROOT`, `RANDOM_PASS_USER` — random password length
  (`16`)
- `SET_RANDOM_PASS` — generated 16 character password
- `SHOW_PASSWORDS` (`no`)

### Ports, health and web

`SERVER_PORTS`, `WEB_SERVER_PORT`, `HEALTH_ENABLED`, `HEALTH_ENDPOINTS` and `SERVICES_LIST` are assigned in the image's `entrypoint.sh` after the env files are read, so a `-e` or `/config/env` value is overwritten; set them there.

- `PORT`, `SERVICE_PORT` (`PORT`)
- `ENV_PORTS` — extra ports; a `/proto` suffix is stripped
- `SERVER_PORTS`, `WEB_SERVER_PORT`, `WEB_SERVER_PORTS`
  (`ENV_WEB_SERVER_PORTS`); port `443` turns SSL on
- `CONTAINER_WEB_SERVER_PROTOCOL` — `https` turns SSL on
- `CONTAINER_WEB_SERVER_WWW_REPO` — git repo cloned into the web root,
  replacing its contents
- `HEALTH_ENABLED` (`yes` in the entrypoint)
- `HEALTH_ENDPOINTS` — comma separated URLs
- `HEALTH_URL` (–)
- `WWW_ROOT_DIR` / `ENV_WWW_ROOT_DIR`
  (`/usr/local/share/httpd/default`)
- `WWW_INIT` — `true` seeds the web root from the default template
- `PHP_DEV_SERVER_PORT`
- `VCAP_APP_HOST` (`0.0.0.0`), `VCAP_APP_PORT` (`19054`)

Text replaced in web and config files:
`SERVER_SITE_TITLE` (`CasjaysDev - Docker Container`),
`SERVICE_PROTOCOL` (`http`), `REPLACE_CONTAINER_IP4` (`127.0.0.1`),
`COPYRIGHT_FOOTER`, `LAST_UPDATED_ON_MESSAGE`.

### Directories and files

Creating and checking these paths: "Path Checks".

- `LOCAL_BIN_DIR` / `ENV_LOCAL_BIN_DIR` (`/usr/local/bin`)
- `WORK_DIR` / `ENV_WORK_DIR`
- `IMPORT_FROM_GIT` — git URL (`https`, `http`, `git`, `ssh`)
- `ENTRYPOINT_PID_FILE` (`/run/.entrypoint.pid`)
- `ENTRYPOINT_INIT_FILE` (`/config/.entrypoint.done`)
- `ENTRYPOINT_DATA_INIT_FILE` (`/data/.docker_has_run`)
- `ENTRYPOINT_CONFIG_INIT_FILE` (`/config/.docker_has_run`)

### Backups

- `BACKUP_DIR` / `ENV_BACKUP_DIR` (`/data/backups`)
- `BACKUP_MAX_DAYS` (–)
- `BACKUP_RUN_CRON` — hours between backups
- `BACK_EXCLUDE_DIR` — extra path to exclude
- `CRON_NAME` — name for a cron job

### SSL and certificates

- `SSL_ENABLED` (`false`)
- `SSL_DIR` — set from `SSL_CONTAINER_DIR` (`/config/ssl`); a `-e
  SSL_DIR` value is overwritten, override it in `/config/env`
- `SSL_CA` (`/config/ssl/ca.crt`)
- `SSL_KEY` (`/config/ssl/localhost.pem`)
- `SSL_CERT` (`/config/ssl/localhost.crt`)
- `FORCE_SSL` — any value regenerates the certificate
- `VALID_FOR` — certificate days
- `RSA` (`4096`), `DAYS_VALID` (`3650`)
- `COUNTRY` (`US`), `STATE` (`NY`), `CITY` (`Albany`)
- `ORG` (`Casjays Developments`), `UNIT` (`CasjaysDev`)
- `CN` (`FULL_DOMAIN_NAME`)
- `CERT_BOT_ENABLED` / `ENV_CERT_BOT_ENABLED` (`false`)
- `CERT_BOT_MAIL` / `ENV_CERT_BOT_MAIL`
- `CERTBOT_DOMAINS` / `ENV_CERTBOT_DOMAINS`

### Application config paths (detected when unset)

`PHP_VERSION`, `PHP_INI_DIR`, `PHP_BIN_DIR`, `HTTPD_CONFIG_FILE`,
`NGINX_CONFIG_FILE`, `CADDY_CONFIG_FILE`, `LIGHTTPD_CONFIG_FILE`,
`CHEROKEE_CONFIG_FILE`, `MYSQL_CONFIG_FILE`, `MARIADB_CONFIG_FILE`,
`PGSQL_CONFIG_FILE`, `POSTGRES_CONFIG_FILE`, `MONGODB_CONFIG_FILE`

Set one to `none` to skip detection.

### Databases

Generic:

- `DATABASE_BASE_DIR` / `ENV_DATABASE_BASE_DIR` (`/data/db`)
- `DATABASE_CREATE` / `ENV_DATABASE_CREATE`
- `DATABASE_USER_NORMAL` / `ENV_DATABASE_USER`
- `DATABASE_PASS_NORMAL` / `ENV_DATABASE_PASSWORD`
- `DATABASE_USER_ROOT` / `ENV_DATABASE_ROOT_USER`
- `DATABASE_PASS_ROOT` / `ENV_DATABASE_ROOT_PASSWORD`
- `DATABASE_DIR_{CUSTOM,SQLITE,REDIS,POSTGRES,MARIADB,MYSQL,COUCHDB,`
  `MONGODB,SUPABASE}` (`/data/db/{type}`)
- `DATABASE_DIR_PGSQL` (`/data/db/postgres`)
- `DATABASE_ADMIN_WWW_ROOT_{TYPE}`
  (`/usr/local/share/httpd/admin/{type}`)
- `SERVER_ADMIN_URL_{TYPE}` (`/admin/{type}`; custom is
  `/admin/dbadmin`, Supabase is spelled `SUPBASE`)

MariaDB:

- `MARIADB_ROOT_HOST` (`%`), `MARIADB_AUTO_UPGRADE` (`yes`)
- `MARIADB_DATABASE`, `MARIADB_USER`, `MARIADB_PASSWORD`,
  `MARIADB_ROOT_PASSWORD` (generic values above)
- `MARIADB_ALLOW_EMPTY_ROOT_PASSWORD`,
  `MARIADB_RANDOM_ROOT_PASSWORD`, `MARIADB_INITDB_SKIP_TZINFO` (–)

PostgreSQL: `PGDATA` (replaced by `DATABASE_DIR_PGSQL` only when that is not the default), `POSTGRES_USER`, `POSTGRES_PASSWORD`

MongoDB:

- `INITDB_ROOT_USERNAME`, `MONGO_INITDB_ROOT_PASSWORD`
- `ME_CONFIG_EDITORTHEME` (`dracula`)
- `ME_CONFIG_MONGODB_URL` (`mongodb://127.0.0.1:27017`)
- `ME_CONFIG_MONGODB_ENABLE_ADMIN` (`true`)
- `ME_CONFIG_BASICAUTH_{USERNAME,PASSWORD}[_FILE]`
- `ME_CONFIG_MONGODB_{ADMINUSERNAME,ADMINPASSWORD}_FILE`
- `ME_CONFIG_MONGODB_AUTH_{USERNAME,PASSWORD}_FILE`
- `ME_CONFIG_MONGODB_CA_FILE`

CouchDB: `COUCHDB_NODENAME` (`NODENAME`), `COUCHDB_USER`,
`COUCHDB_PASSWORD`; each also as `ENV_…`

### Set by the scripts (read only)

`INIT_DATE`, `ENTRYPOINT_FIRST_RUN`, `DATA_DIR_INITIALIZED`,
`CONFIG_DIR_INITIALIZED`, `SERVICE_NAME`, `SERVICE_PID_FILE`,
`SERVICE_IS_RUNNING`, `SERVICE_EXIT_CODE`, `START_SCRIPT`

## App-specific bin scripts

Extra scripts in `rootfs/usr/local/bin/` that `gen-dockerfile` does not generate are
repo-owned. Their `@@Template` header governs maintenance:

- `@@Template : shell/sh` — boilerplate synced from `$TEMPLATE_DIR/scripts/shell/sh`;
  `#!/usr/bin/env sh`, `set -e` only (`pipefail` is a bashism — must NOT appear)
- `@@Template : shell/bash` — synced from `shell/bash`; `set -eo pipefail` required
- No `@@Template` header — hand-written; never modified by tooling
- A script with `#!/usr/bin/env bash` runs in an image that has bash: Alpine-based images (`alpine`, `python:alpine`, `node:alpine`) have only the BusyBox `sh`, so an image that runs bash scripts is built FROM a Debian-based base (`debian`, `python:slim`, `node:slim`) or installs bash first (`apk add --no-cache bash`)

## init.d scripts — critical rules

**Each service gets its own numbered init.d script. Never merge or remove services.**
`__start_init_scripts` sources every `*.sh` in sort order — multi-process repos have one
script per daemon (`01-named.sh`, `02-nginx.sh`, `03-php-fpm.sh`, …).

init.d scripts are **regenerated, never patched in place** — old copies may call functions
removed from the current `functions/entrypoint.sh`. Generate fresh via
`gen-script other/start-service` (or `gen-dockerfile --startup`), then restore the
app-specific values. They are `#!/usr/bin/env bash` with `set -eo pipefail`.

Required variables in every init.d script:

```bash
SERVICE_NAME="myapp"
EXEC_CMD_BIN='myapp'
EXEC_CMD_ARGS=''
EXEC_PRE_SCRIPT=''
SERVICE_USES_PID=''
SERVICE_STOP_SIGNAL="TERM"
IS_WEB_SERVER="no"
IS_DATABASE_SERVICE="no"
USES_DATABASE_SERVICE="no"
DATABASE_SERVICE_TYPE="sqlite"
RUNAS_USER="root"
```

Directory variables:

```bash
DATA_DIR="/data/$SERVICE_NAME"
CONF_DIR="/config/$SERVICE_NAME"
ETC_DIR="/etc/$SERVICE_NAME"
LOG_DIR="/data/logs/$SERVICE_NAME"
TMP_DIR="/tmp/$SERVICE_NAME"
RUN_DIR="/run/$SERVICE_NAME"
ROOT_FILE_PREFIX="/config/secure/auth/root"
USER_FILE_PREFIX="/config/secure/auth/user"
```

### All variables a service script may set

These are edited per service, not passed to the container:

- Command: `EXEC_CMD_BIN`, `EXEC_CMD_ARGS`, `EXEC_PRE_SCRIPT`,
  `CMD_ENV`, `RESET_ENV` (`no`), `PRE_EXEC_MESSAGE`,
  `POST_EXECUTE_WAIT_TIME` (`1`, minutes)
- Lifecycle: `SERVICE_USES_PID` (`no` for config-only services),
  `SERVICE_STOP_SIGNAL` (`TERM`)
- Type: `IS_WEB_SERVER`, `IS_DATABASE_SERVICE`,
  `USES_DATABASE_SERVICE` (all `no`), `DATABASE_SERVICE_TYPE`
  (`sqlite`)
- Paths: `DATA_DIR`, `CONF_DIR`, `ETC_DIR`, `TMP_DIR`, `RUN_DIR`,
  `LOG_DIR`, `VAR_DIR`, `ADDITIONAL_CONFIG_DIRS`,
  `ADD_APPLICATION_FILES`, `ADD_APPLICATION_DIRS`

## Hook functions

The `start-service` template generates all outer hooks fully implemented. Customise one by
defining the matching `*_local()` function in the init.d script; each outer hook calls it when
it is defined. The template defines none itself: `/config/env/{SERVICE_NAME}.local.sh` holds
user fallbacks that never replace a hook the script defines.

| Outer hook (do not redefine) | Customise via |
|------------------------------|---------------|
| `__run_precopy` | `__run_precopy_local` |
| `__execute_prerun` | `__execute_prerun_local` |
| `__run_pre_execute_checks` | `__run_pre_execute_checks_local` |
| `__update_conf_files` | `__update_conf_files_local` |
| `__pre_execute` | `__pre_execute_local` |
| `__post_execute` | `__post_execute_local` |
| `__pre_message` | `__pre_message_local` |
| `__update_ssl_conf` | `__update_ssl_conf_local` |
| `__create_service_env` | — |
| `__run_start_script` | — |
| `__run_secure_function` | — |

## PID sentinel guard

Every init.d script must guard on exactly this sentinel — leading dot, no underscores in
the filename portion; any other form silently skips the guard:

```bash
if [ ! -f "/run/.start_init_scripts.pid" ]; then
  echo "__start_init_scripts function hasn't been Initialized" >&2
  SERVICE_IS_RUNNING="no"
  __script_exit 1
fi
```

## Volumes

`dockersrc/{name}` images never declare `VOLUME` — they are toolchain/distro base
images (OS repos, `go`/`rust`/`android` toolchains), not long-running services with
state to persist. No Dockerfile in this repo family ships a `VOLUME` instruction,
including for directories that look stateful (module caches, package caches,
GOPATH-style tool directories) — those are build-time/runtime cache locations
owned by the image, not user data. `/config` and `/data` persistent-volume
mount points belong to `casjaysdevdocker/{name}` app repos only (see
`CASJAYSDEVDOCKER.md` → "Volumes"), which run an actual service `FROM
casjaysdev/{name}`.

---

# PART 6: README.md STANDARD LAYOUT

Base image layout (`dockersrc/{name}` → `casjaysdev/{name}`). Substitute `{name}`;
this repo family has no `-p` port mappings unless `SERVICE_PORT` is set in
`.env.scripts` — omit all port sections when it is empty.

````markdown
## 👋 Welcome to {name} 🚀

{name} README


## Install my system scripts

```shell
 sudo bash -c "$(curl -q -LSsf "https://github.com/systemmgr/installer/raw/main/install.sh")"
 sudo systemmgr --config && sudo systemmgr install scripts
```

## Automatic install/update

```shell
dockermgr update os {name}
```

## Install and run container

```shell
mkdir -p "/var/lib/srv/root/docker/casjaysdev/{name}/latest"
git clone "https://github.com/dockermgr/{name}" "$HOME/.local/share/CasjaysDev/dockermgr/{name}"
cp -Rfva "$HOME/.local/share/CasjaysDev/dockermgr/{name}/rootfs/." "/var/lib/srv/root/docker/casjaysdev/{name}/latest/"
docker run -d \
--restart always \
--privileged \
--name casjaysdev-{name}-latest \
--hostname {name} \
-e TZ=${TIMEZONE:-America/New_York} \
-v "/var/lib/srv/root/docker/casjaysdev/{name}/latest/data:/data:z" \
-v "/var/lib/srv/root/docker/casjaysdev/{name}/latest/config:/config:z" \
casjaysdev/{name}:latest
```

## via docker-compose

```yaml
version: "2"
services:
  ProjectName:
    image: casjaysdev/{name}
    container_name: casjaysdev-{name}-latest
    environment:
      - TZ=America/New_York
      - HOSTNAME={name}
    volumes:
      - "/var/lib/srv/root/docker/casjaysdev/{name}/latest/data:/data:z"
      - "/var/lib/srv/root/docker/casjaysdev/{name}/latest/config:/config:z"
    restart: always
```

## Get source files

```shell
dockermgr download src os {name}
```

## Build container

```shell
git clone "https://github.com/dockersrc/{name}" "$HOME/Projects/github/dockersrc/{name}"
cd "$HOME/Projects/github/dockersrc/{name}" && buildx all
```

## Authors

🤖 casjay: [Github](https://github.com/casjay) 🤖
⛵ casjaysdev: [Github](https://github.com/dockersrc) [Docker](https://hub.docker.com/u/casjaysdev) ⛵
````

---

# PART 7: CI/CD WORKFLOWS

## Generated workflow (`gen-dockerfile actions`)

`gen-dockerfile actions` writes `.gitea/workflows/build.yml` from the current
`Dockerfile`; versioned variants get `build.{ver}.yml` (named `Build and Push {ver}`, no
schedule trigger, fixed version tag only). All actions are SHA-pinned — never tag-pinned.

- **Triggers:** `push` to `main`, a schedule every 3 days (`cron: "0 0 */3 * *"`, UTC; no monthly schedule), `workflow_dispatch`
- **Registry strategy:** always logs in to the Gitea registry with a package-scoped token
  (`secrets.PKG_REGISTRY_TOKEN`, user `vars.PKG_REGISTRY_USER` falling back to
  `github.actor`, host `vars.PKG_REGISTRY` falling back to `github.server_url` without its
  scheme); the Actions job token (`secrets.GITHUB_TOKEN`) is not accepted by the registry.
  Secret and variable names the project defines must not start with `GITEA_` or `GITHUB_`
  (runner-provided names such as `GITHUB_TOKEN` are used as they are). Conditionally logs
  in to Docker Hub when `vars.DOCKER_USERNAME` is set (`vars.DOCKER_USERNAME` +
  `secrets.DOCKER_PASSWORD`, falling back to `secrets.DOCKER_TOKEN`; `vars.DOCKER_REGISTRY`
  overrides the registry, `vars.DOCKER_ORG` the namespace)
- **Runner:** `runs-on: act_runner` with `container.image: catthehacker/ubuntu:act-latest`;
  no `type=gha` cache
- **Platforms:** `linux/amd64,linux/arm64`
- **build-args:** only `BUILD_DATE`, `GIT_COMMIT`, `BUILD_VERSION`
- **Tags pushed:** date tag (`yymm`) + `latest` (or the fixed variant version) to both
  registries
- **Annotations:** mirror the OCI label standard (PART 2), with `url`/`source`/
  `documentation` set to the workflow's repository URL

**Run history cleanup:** After a successful run, the AI has standing permission to delete every older completed failed run and its logs for the same workflow and ref, without asking. If no successful run exists for that workflow/ref, retain failures for diagnosis. Preserve running and successful runs, tags, releases and published artifacts. The provider is the one `git remote get-url origin` names (GitHub, Gitea, Forgejo, GitLab and so on); use existing authenticated access to it only; never add credentials, secrets or permissions. Artifact retention remains separate.

## Legacy workflow (`docker.yaml`)

A hand-crafted `.gitea/workflows/docker.yaml` may exist in older repos — reference copy in
the org-level `.github` repo. **Never overwrite it, and never use it as a template for new
work** — it uses tag-pinned actions and retired secret names. All new/updated workflows
come from `gen-dockerfile actions`.

---

# PART 8: VERIFICATION & COMMIT

## Syntax gates

Every unit of work must pass all applicable local verification gates before commit, regardless of task type or files changed. Fix failures and rerun the affected gates until they pass; CI being absent or filtered never waives local verification.
A project built from this template is incomplete until every applicable requirement in this AI.md is implemented, every specified test and validation gate passes, and every applicable final checklist item is complete. A failed test or gate blocks commit. Never delete, skip, weaken, or bypass a test or gate just to make it pass; fix the implementation or a demonstrated defect in the test/spec while preserving the intended coverage. Commit only after all required checks and checklist items pass.


Every touched script must pass before commit:

```bash
for f in rootfs/usr/local/bin/*; do
  [ -f "$f" ] || continue
  case "$(head -1 "$f")" in
    *bash*) bash -n "$f" || exit 1 ;;
    *sh*)   sh -n "$f"   || exit 1 ;;
  esac
done

bash -n rootfs/usr/local/etc/docker/functions/entrypoint.sh

for f in rootfs/root/docker/setup/0*.sh rootfs/usr/local/etc/docker/init.d/*.sh; do
  [ -f "$f" ] || continue
  bash -n "$f" || exit 1
done
```

## Dead-reference gates

After any regeneration:

1. No script references an env var removed from `.env.scripts` (diff-driven check).
2. No script calls a function absent from both the current
   `functions/entrypoint.sh` and the script itself.
3. No `__copy_templates` call remains in the `init.d/` scripts or the repo `bin/` scripts (retired with `DEFAULT_TEMPLATE_DIR`); `functions/entrypoint.sh` itself still defines and uses it.

## Commit

```bash
git status --porcelain
git diff --stat
```

Write `.git/COMMIT_MESS` from the actual diff — subject ≤64 chars that names the actual change (never a status line such as "all todo items completed"), body as
`- path: change` bullets covering every changed file. Then:

```bash
gitcommit --dir "$(git rev-parse --show-toplevel)" all
```

`git commit` / `git push` directly are forbidden. Never commit with a failing syntax
gate.

## Project Memory (.claude/memory/)

Durable, repo-specific knowledge discovered during work on this image — a template
quirk, a base-image gotcha, a decision on why something deviates from the generated
default — belongs in `.claude/memory/`, not only in a commit message or chat. Committed
to the repo, not gitignored. One markdown file per topic, YAML frontmatter (`name`,
`description`, `type: project`), indexed by `.claude/memory/MEMORY.md`, read on demand.
Same credential-masking rule as everywhere else — never store secrets. `~/.claude/**`
(global) stays read-only, deployed only via `claudemgr/config`'s `install.sh`;
`.claude/memory/` here is read/write in this repo directly.

---

# PART 9: EXAMPLES FROM REAL REPOS

Real excerpts from live `dockersrc` repos, showing how the conventions look in
practice. Use these as reference patterns — do not copy them verbatim into other
repos; adapt names, paths, and versions.

## 9.1 — Non-stub `05-custom.sh` (toolchain install, from `dockersrc/go`)

A base/toolchain repo owns its `05-custom.sh` when it installs anything beyond
packages. The go repo (221 lines) shows the full pattern: env block, helper
functions, download with retries, verification, cleanup. Key excerpt:

```bash
# Set bash options
set -eo pipefail
# __is_true: see "Non-negotiable rules"
__is_true "${DEBUGGER:-}" && echo "Enabling debugging" && set -x$DEBUGGER_OPTIONS
# Force IPv4 for all curl calls in this script — the base image IPv6 routing
# intercepts *.github.com and presents a cert for casjay.in, causing SAN mismatch
printf -- '-4\n' > /root/.curlrc
# - - - - - - - - - - - - - - - - - - - - - - - - -
# Set env variables
VERSION="202607271500-git"
CUSTOM_EXITCODE=0

# Installation root for the Go distribution (not GOPATH)
CUSTOM_GOINSTALL_DIR="/usr/local/go"
# GOPATH: module cache, pkg index, user-installed binaries — build/runtime cache
# owned by the image, not a persistent VOLUME (dockersrc images never declare one)
CUSTOM_GOPATH_DIR="/usr/local/share/go"
# Baked-in tool binaries land here so they are on the default PATH
CUSTOM_GOBIN_DIR="/usr/local/bin"
# Throwaway build cache used only during this image build layer
CUSTOM_GOCACHE_BUILD="/tmp/go-build-cache"

# - - - - - - - - - - - - - - - - - - - - - - - - -
# Helpers

# Return the latest release tag from GitHub; retries up to 3 times on transient errors
# (rate-limit 403s are common in parallel multi-platform builds without a token).
# Set GITHUB_TOKEN to raise the authenticated rate limit (5000 req/hr vs 60 req/hr).
__gh_latest() {
  local repo="$1"
  local filter="${2:-.tag_name}"
  ...
}
```

Patterns to note:

- Comments sit ABOVE the line they describe, never inline
- All script-local variables carry a `CUSTOM_` prefix so a dead-variable audit can
  distinguish them from template-provided vars
- Version resolution queries the upstream API with retries and a pinned fallback —
  never a hardcoded latest version
- Everything downloaded is verified (checksum or successful `--version` run) before
  the script exits 0

## 9.2 — Stub `05-custom.sh` (from `dockersrc/alpine`)

Pure OS base repos keep the generated 43-line stub untouched — header, bash
options, `exitCode=0`, exit. A stub is template-owned: `gen-dockerfile` may
overwrite it freely. The moment a repo adds real logic to `05-custom.sh` it becomes
repo-owned and must never be regenerated (PART 2 ownership rules).
