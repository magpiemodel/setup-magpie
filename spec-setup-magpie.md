# setup-magpie.sh - spec (unified day-one course setup)

Status: implemented in setup-magpie.sh (tests: tests/test-setup-magpie.sh,
1390 assertions (1389 when shellcheck is absent), all green on a Linux
x86_64 dev host). Date: 2026-12-09.

## 1. Purpose

`setup-magpie.sh` is the students' ONE day-one file: download it, run
`bash setup-magpie.sh` on macOS (Apple Silicon or Intel) or in WSL Ubuntu,
and the machine ends up ready for MAgPIE - git, opencode + nono + HU
config, the course tool chain (R, gfortran, pandoc, TinyTeX, GAMS +
course licence), the pinned nono profiles, a `~/magpie` clone, a checks
block (unsandboxed + inside the sandbox gate), and ONE completed full
default run (solve + default
output scripts) INSIDE the course sandbox. Exit 0 guarantees all of it.

It replaces `setup-ubuntu.sh` and `setup-macos.sh` (see 3) and is built
on the skeleton of `magpie-opencode.sh`: the same helpers, the same
error model, the same work-dir layout under `~/setup-magpie`.
`magpie-opencode.sh`
stays the daily launcher; the two scripts never clash (see 2).

Support model as in the old course scripts, new transport: students post
their progress and every failure (step text + capped log tail) to a PIK
Nextcloud upload-only folder (see 9), where the teacher reads them under
each machine's animal code name. There is no AI help block any more: on
failure the screen names the step, the code name and the path of
`setup-log.txt`, and that is what the student sends the TA.

## 2. Design decisions

- One file, both OSes. Branch on `uname` (Darwin | Linux), like
  `magpie-opencode.sh`. Shebang `#!/usr/bin/env bash` from line 1, run
  via `bash` only, baseline bash 3.2 (macOS stock /bin/bash) - no `[[`,
  no arrays, no `local`, no `$RANDOM`, no process substitution.
- The upload feed and the animal code name are KEPT (unlike
  `magpie-opencode.sh`): the teacher reads the posts on course day.
  The handle is `Animal+3digits` in `~/setup-magpie/.magpie-course-handle`,
  picked
  from `/dev/urandom` (no `$RANDOM`). First creation is atomic
  (noclobber): two concurrent first runs converge on one name. It is an
  internal per-machine id (feed posts and the username replacement),
  logged by `magpie_greet` but never greeted with on screen: the student
  reads the code name in the `system:` check header and, on a failure,
  in the verdict line. There is no interactive prompt.
- All state lives in the work dir `~/setup-magpie` (`MAGPIE_SETUP_DIR`,
  derived from `$HOME`, so the harness's fake HOME scopes every path):
  `setup-log.txt`, `.setup.lock/`, `.keepalive.pid`, downloads, the
  full-run marker `.setup-fullrun-ok`, the full-run child log
  `.setup-fullrun-child.log` (restart-signature probe input, overwritten
  per attempt), the readiness-gate child log
  `.setup-gate-child.log` (the gate's probe + repair output, overwritten
  per gate call - the reason the library is not ready lives only there,
  6.10) and the handle file
  `.magpie-course-handle`. `~/magpie` is reserved for the clone plus
  the repo-native artifacts the repo itself produces (`renv/`,
  `output/`, ...); only the clone step ever creates it. The SAME file
  names are used by `magpie-opencode.sh`'s work dir, so both scripts
  share one layout.
- `magpie_sweep_legacy` runs at entry (after creating the work dir,
  before the first step) and migrates machines whose state still sits
  in the old locations: the old `~/magpie/setup-log.txt` MOVES in (an
  existing work-dir log gets it APPENDED - history survives), the
  markers `.setup-finished` and `.setup-fullrun-ok` MOVE unless a
  work-dir copy already exists (current state wins, the shadowed old
  file is dropped), and `~/.magpie-course-handle` MOVES to the work dir
  when no handle exists yet (students keep their code name). The
  leftover names of dead layouts are deleted (`setup-dl-*`,
  `opencode-dl.tgz`, `opencode-extract/`, `nono-dl.tar.gz`,
  `nono-extract/`, `setup-help.txt`, `setup-help-profile.json`,
  `.keepalive.pid`, `.setup.lock/` under `~/magpie`), and the old
  relocation folder `~/.magpie-course` is removed (its copy regenerates
  on demand). `.setup-finished` stays `magpie-opencode.sh`'s finish
  marker ONLY - this script never writes it (the sweep may move an
  existing one into the work dir), so running both scripts side by side
  stays consistent. Every removal is best-effort (`2>/dev/null ||
  true`) - a machine where one rm fails must still run - and the
  function always returns 0. The clone guard's allowlist keeps all
  these names anyway: it is the second line for leftovers the sweep
  could not remove, and a leftover or foreign-looking file must never
  block a clone. Content that is genuinely not the clone moves aside to
  a dated folder (`~/magpie-<date>`, 6.8) rather than failing the run -
  nothing is ever deleted from `~/magpie`.
- Extra downloads (GAMS, R, gfortran, pandoc) go under
  `~/setup-magpie` named `setup-dl-*` and are deleted on success AND in
  the EXIT trap - a crash never leaves foreign files behind. Leftover
  or partial magpie RUN folders (`output/default_*`) are NEVER cleaned
  or touched.
- No Homebrew anywhere (Homebrew 5 refuses Intel Macs). macOS R /
  gfortran / pandoc / GAMS are pinned `.pkg` downloads, sha256-checked,
  installed with `sudo installer -pkg ... -target /`, each
  skip-if-done. Xcode CLT installs unattended via `softwareupdate`.
- Sudo is asked once, first, right after the lock - the student types
  the password while paying attention, then sees
  `OK: password accepted - please wait` (through the
  `magpie-opencode.sh` warm loop + keep-alive). The in-step warm calls
  remain as a timestamp-expiry fallback. The keep-alive stops
  right after the licence step - no later step touches sudo - and
  again BEFORE the sandbox gate; `magpie_stop_keepalive` also runs
  `sudo -k`, so no warm sudo credential may exist while a sandboxed
  process runs.
- Errors are only reported when reproducible (the `magpie-opencode.sh`
  model): in-step retries, then one full second pass in a fresh
  process; only a failure repeating in pass 2 prints the failure verdict
  (step, code name, log path - no `##` help block any more) and exits 1.
  This REPLACES the old course scripts' "continue
  after FAIL and keep installing" behaviour.
- The run ends with: unsandboxed checks -> all PASS: sandbox gate
  (`nono run --profile magpie-profile -- ... bash <thisfile>
  --check-only`) -> full default run inside the same sandbox (see 6.10)
  -> the SETUP COMPLETE verdict (screen + log) -> feed "run finished" ->
  exit 0.
  Any FAIL (step-level, check, or gate): feed the FAIL line(s), print
  the failure verdict (step, code name, log path), exit 1.
- The full default run (about an hour on the students' machines, since
  a first run restarts R once) is part of the exit-0 guarantee. Escape
  hatch: env `MAGPIE_FULL_RUN=0` skips it (screen + feed note, checks
  line SKIP, no marker - setup still exits 0). The run gets ONE attempt
  plus one sanctioned retry, keyed to named crash signatures only -
  never to a generic error (6.10); any other failure goes straight to
  the failure verdict, exit 1 - the next manual rerun redoes it (the
  marker stays unwritten until verified).
- Licence-free mode: the flag `--no-course-licence` (or the same name as
  exported env `MAGPIE_NO_COURSE_LICENCE=1`) declares a machine that is
  MEANT to have no course gamslice - a CI runner, any machine before the
  teachers paste a licence. The declaration itself changes no verdict:
  it only replaces the demo/expired-licence FAIL with a SKIP (8), and
  that SKIP is what sets `MAGPIE_SOLVE_UNTESTED` - the fact every later
  part reads. Every other licence outcome (gams missing, licence file
  gone, no temp folder) still FAILs, and with a real course licence the
  banner PASSes first, so the flag has nothing left to say. The mode is
  exported: the sandbox-gate child gets it spelled into its `env` list,
  the pass-2 re-exec inherits it without arguments. The run then closes
  honestly - the full-run step runs the readiness gate in place of the
  solve (6.10), and the verdict and the log's final line carry a
  "solve NOT tested" caveat (10). Without the flag the student path is
  byte-identical.
- Deterministic data folders: `MADRAT_MAINFOLDER=$HOME/.madrat`
  (madrat mainfolder, cache lives under it) and
  `RENV_PATHS_CACHE=$HOME/.cache/R/renv` are fixed (not
  env-overridable), exported into the run, written as grep-guarded rc
  lines (`magpie_register_caches`), and passed explicitly into every
  sandboxed child - the nono profile grants read+write in exactly
  these folders.
- Non-transactional renv installs (I18): `RENV_CONFIG_INSTALL_TRANSACTIONAL=false`
  rides the same channels as those two folders (rc line + spelled into
  both sandboxed env lists), because renv 1.2.4 - the version magpie
  pins - deletes the WHOLE project library when a single package build
  fails its transactional rollback; non-transactional mode loses only
  the failed package (6.10).
- rc lines stay clean and never duplicate: `magpie_rc_newline` closes a
  missing final newline before an append, so a new export cannot merge
  into the file's last line. Dedupe recognition is exact - the fixed
  variables use anchored `^export NAME=` greps, PATH entries use
  `magpie_rc_has_path` (adjacency check: only a real PATH field counts,
  comments and longer paths do not).
- Disk guard has two tiers (from the old scripts, env-overridable,
  raised for the full run): below `MAGPIE_DISK_ABORT_GB=9` the run
  aborts with the failure verdict; below `MAGPIE_DISK_WARN_GB=18` a
  warning goes on
  screen and to the feed.
- `HU_API_KEY`: exported for the run AND written as one grep-guarded
  rc line - there is no launcher in this script, students may start
  opencode later from a fresh terminal (the real credential is
  injected by nono).
- magpie is cloned by this script (`git init` + remote + `ls-remote` +
  fetch + `checkout -B`, the non-empty-directory-safe pattern from
  `magpie-opencode.sh`), so students never clone anything by hand (and
  the run needs no to-do list at the end).

## 3. Files

- `setup-magpie.sh` - student deliverable (standalone, both OSes)
- `spec-setup-magpie.md` - this file
- `tests/test-setup-magpie.sh` - offline harness (Linux x86_64 + AVX2
  host - the pinned GAMS/opencode builds - else exit 77 skip)
- `magpie-opencode.sh`, `tests/test-magpie-opencode.sh` - bug fix
  (round 4, maintainer-approved): EXIT cleanup is gated on lock
  ownership, so a non-owner exit no longer kills the running owner's
  sudo keep-alive; `spec-magpie-opencode.md` - cross-references and the
  cleanup wording updated; `README.md` - untouched
- `setup-ubuntu.sh`, `setup-macos.sh`, `spec.md` - REMOVED, superseded
  by `setup-magpie.sh` and this spec.

## 4. Pinned block (top of file, machine-filled - not hand-edited per course)

Every line starts at column 0 (`^VAR=`) so the test harness and
re-pinning can sed them; the placeholder guard aborts instantly while
any pin is empty or `TBD`.

- From `magpie-opencode.sh` (verbatim): `OPENCODE_VERSION` 2.2.7 + four
  target shas, `NONO_VERSION` 0.81.0 + four target shas,
  `NONO_PACK_VERSION` 0.4.2.
- From the old scripts: `GAMS_VERSION` 54.6.1 -
  `GAMS_URL_LINUX_X64` + `GAMS_SHA256_LINUX_X64`
  (ac198c62...fd34eb1), `GAMS_URL_DARWIN_ARM64` +
  `GAMS_SHA256_DARWIN_ARM64` (0cb71b96...ed1223b),
  `GAMS_URL_DARWIN_X64` + `GAMS_SHA256_DARWIN_X64`
  (f02a3392...1e8276).
- NEW macOS pins (verified live 2026-11-12, sizes cross-checked against
  HEAD `content-length`):
  - `GFORTRAN_VERSION=14.2`, `GFORTRAN_URL=
    https://mac.r-project.org/tools/gfortran-14.2-universal.pkg`
    (universal), sha256 `ec462d465f093eeee0623d2b5d327bd1038313b985034b766462957e36d7aadd`.
    Target folder: `/opt/gfortran` = `MAGPIE_GFORTRAN_DIR_NEW` (6.4).
  - `R_VERSION=4.6.2`, per-arch pkgs (no universal pkg is published):
    `R_URL_DARWIN_ARM64=.../sonoma-arm64/base/R-4.6.2-arm64.pkg` sha256
    `a678b4db1fcd71b1b1cc58edcfa4a8d36ee012a02659dde9eab9366e93571157`;
    `R_URL_DARWIN_X64=.../big-sur-x86_64/base/R-4.6.2-x86_64.pkg` sha256
    `aa9b1dba09cc69710571ad93efba26a9bcb5a0098543dadc4bb8e419a423195e`.
  - `PANDOC_VERSION=3.14`, per-arch pkgs:
    `PANDOC_URL_DARWIN_ARM64=https://github.com/jgm/pandoc/releases/
    download/3.14/pandoc-3.14-arm64-macOS.pkg` sha256
    `33f1049a362f782b2f2ee81d99d110d0283047312650ce1ab7f5c9116ec9ca51`;
    `PANDOC_URL_DARWIN_X64=...x86_64-macOS.pkg` sha256
    `145a39969291a8af79fe81037be3eb6e56511f0056b4dfd562571312f0b9b7c7`.
  - I18 R build libraries (6.4): `JPEGSRC_VERSION=9f`,
    `JPEGSRC_URL=https://www.ijg.org/files/jpegsrc.v9f.tar.gz` sha256
    `04705c110cb2469caa79fb71fba3d7bf834914706e9641a4589485c1f832565b`;
    `LIBPNG_VERSION=1.6.50`,
    `LIBPNG_URL=https://download.sourceforge.net/libpng/libpng-1.6.50.tar.gz`
    sha256 `708f4398f996325819936d447f982e0db90b6b8212b7507e7672ea232210949a`.
- Re-pin per asset: `curl -fsSL <url> | sha256sum` (macOS:
  `shasum -a 256`). New versions: check
  https://cran.r-project.org/bin/macosx/ (R),
  https://mac.r-project.org/tools/ (gfortran),
  https://github.com/jgm/pandoc/releases/latest (pandoc),
  https://www.ijg.org/files/ (jpegsrc),
  https://sourceforge.net/projects/libpng/files/ (libpng), the GAMS CDN
  distributions folder, and the opencode npm registry / nono releases.

The TEACHER SECTION sits at the very top of the file, above the pinned
block, so the fill-ins are what a teacher meets on opening it. It holds
`STATUS_URL` (committed `""` = feed off - without the share credentials
the endpoint answers nothing anyway; see 9),
`magpie_licence_text()` - the single place the teacher pastes
`gamslice.txt` (placeholder still inside = early warning on screen +
feed, nothing is written) - and `MAGPIE_COURSE_LICENSEE`
(`Potsdam-Institut`): the substring the checks demand in the GAMS
banner whenever it is set - embedded or not (see 6.6 and 8; without an
embedded gamslice the banner must additionally carry no demo/expired
wording); empty = weak generic check only. Both fill-ins are
hash-neutral: the feed's version hash masks them (see 9), so a build
keeps exactly one hash across filled copies.

## 5. Script skeleton and order of operations

Same scoped-redirect entry as `magpie-opencode.sh`: the real terminal is
saved on fd 4, the whole main run goes to `~/setup-magpie/setup-log.txt`,
screen output only through `magpie_say` (the sandbox-gate child is
log-only, 6.7). Before the redirect the entry creates the work dir
(failure verdict: `cannot create ~/setup-magpie`) and runs
`magpie_sweep_legacy` (2) - the entry NEVER creates `~/magpie`, only
the clone step does. The `--check-only` child (env
`MAGPIE_CHECK_ONLY=1` or argument) is branched BEFORE the work dir
creation and the log
redirect - it writes no log, takes no lock, runs no installs, creates
and sweeps nothing. Flags are recognized in EVERY argument, so the
order of `--check-only` and `--no-course-licence` does not matter; the
licence flag sets the exported mode variable of 2.
`--script-hash` exits even earlier: it prints the build's feed hash
(9) and leaves - no log, handle, lock, feed or relocation.

Order: OS detect (`MAGPIE_OS`, `MAGPIE_RC` = `~/.zshrc` / `~/.bashrc`) ->
`HU_API_KEY` export -> check-only branch (greet + checks + exit) ->
greet + feed "setup: start" -> root guard -> pin placeholder guard -> disk
check (two tiers) -> licence placeholder check (warn early, reaches the
feed before the long installs) -> take the mkdir lock (+ traps; the lock
OWNER's EXIT cleanup also removes `setup-dl-*` - a second window that
exits with "already running" never touches the first run's state) -> sudo prompt
first (warm loop + keep-alive, echo `OK: password accepted - please
wait`; silent when the timestamp is already warm) -> `step_os_base` (apt git/curl only
if missing; CLT unattended on macOS) -> opencode install (pinned npm
tgz, AVX2/musl checks) -> nono install (pinned GitHub tarball to
`~/.nono/bin`) -> PATH fixes -> opencode config -> HU key rc line ->
cache folders + rc lines -> OS tool steps -> TinyTeX + tex PATH -> GAMS
install + PATH -> licence -> stop keep-alive + `sudo -k` -> nono pack
pull/pin -> `magpie-profile` build -> magpie clone -> SDK pin (macOS
only, 6.9) -> checks -> (green:
sandbox gate, full default run
(6.10), the SETUP COMPLETE verdict, feed "run finished", exit 0). Every slow step that
RUNS gets one `[HH:MM:SS] - installing ...` heads-up; installs print
`OK:` lines. Screen lines stay student-readable: tool internals (rc
PATH edits, licence file paths, nono profile/pack mechanics, the 9P
relocation) and the `magpie_greet` handle line are log-only, and
heads-up/OK labels use what students
meet in the course (R, pandoc, GAMS, magpie, "R packages", "course
sandbox settings") - never apt/pkg/renv/clone jargon.
The keep-alive stops right after the licence step (no later step
touches sudo) and again before the gate; `sudo -k` drops the cached
timestamp, so no warm sudo exists while the gate child OR the full run
sandbox executes.

## 6. Steps

### 6.1 OS base (from `magpie-opencode.sh`, verbatim)

Linux: skip when git AND curl resolve; else `apt-get update` + install
git curl (sudo warm inside). macOS: system curl verified; Xcode CLT via
`touch installondemand` + `softwareupdate --list` (newest label) +
`sudo softwareupdate --install` - no GUI, no rerun dance.

### 6.2 opencode, nono, opencode config, nono pack (verbatim)

Identical to `magpie-opencode.sh` 6.3/6.4/6.7/6.8 (pinned archives,
checksum, extract, `~/.opencode/bin`, `~/.nono/bin`, PATH registration,
HU LLM3 config with `.bak` protection and the `vLLM PIK HPC` keep guard
(an existing config containing that provider marker - a teacher/dev
local vLLM endpoint, force-destroyed on the maintainer's machine on
2026-11-18 - is left untouched: no write, no `.bak`, repair included;
students by design have no pre-existing config and the course config
never carries the marker), pack pull at
`nolabs-ai/opencode@$NONO_PACK_VERSION` + drift force-re-pull + `nono
pin`). Feed lines "setup: opencode installed" / "setup: nono installed"
/ "setup: nono profile pulled" at the old milestones.

### 6.3 Course tools - Linux

One step: base tools (`git wget zip unzip r-base pandoc
build-essential cmake gfortran`) plus the full -dev library list from
the old `setup-ubuntu.sh` (gdal, fontconfig, freetype, fribidi, gdal,
git2, glpk, harfbuzz, jpeg, netcdf, png, poppler-cpp, cairo, ssl,
tiff5, udunits2, xml2, uv1, pari-gp, qpdf) and `libcurl4-openssl-dev`
only - Ubuntu 26.04 marks the two `libcurl4-*-dev` flavours as
conflicting (feed Lynx729), and renv source builds need the openssl
one alone. `Acquire::Retries=3`, `magpie_sudo_warm` inside. A failed
bulk install logs one escalation: `dist-upgrade -y` (stale WSL images
carry runtime libs older than the -dev candidates), then the same
install runs again inside the attempt (`magpie_apt_tools_install`
helper). The body then verifies the result: `pandoc` on PATH AND
`magpie_have_r` (Rscript >= 4.3) - an apt `r-base` older than 4.3 must
not read as success here. Up front, `magpie_ubuntu_floor` rejects
Ubuntu < 24.04 (its `r-base` is older than 4.3): `magpie_fail` names
the fix - `wsl --install -d Ubuntu-26.04`, the current LTS (course-
tested), while the floor itself stays 24.04 so existing 24.04 installs
are untouched - instead of letting the checks fail much later; it reads
`/etc/os-release`, env-overridable via
`MAGPIE_OS_RELEASE`. Skipped when R >= 4.3, pandoc AND the build
libraries are all present (`magpie_apt_have_devlibs`: `dpkg -s` on nine
representative packages, status `install ok installed` required). All
three apt calls (also the git/curl one in 6.1) carry
`-o DPkg::Lock::Timeout=120`: the old feed's biggest Linux failure
cluster (`FAIL apt install of libraries`) is the dpkg lock held by
WSL's unattended-upgrades - far past the step-retry waits. apt now
waits up to 2 min per attempt for the lock (option since apt 1.9.11,
i.e. Ubuntu 20.04+ = the WSL floor).

### 6.4 Course tools - macOS

Three pinned-pkg steps and one source-seed step, each skip-if-done:
gfortran (skip: the FC probe below), R (skip: `Rscript` >= 4.3), R
build libraries (skip: both headers under `/opt/R/<arch>`), pandoc
(skip: `pandoc` on PATH).
**R build libraries (I18).** `magpie_step_r_libs` seeds libjpeg +
libpng into R's external-library home `/opt/R/<arch>` (named on the
CRAN macOS page; R package builds search it with `-I`/`-L`, measured on
CI) from the two pinned autotools tarballs (4): plain
`./configure && make -j2 && sudo make install`, then
`sudo chmod -R a+rX`. Why: CRAN's mac binary tree can lag the source
tree, and lagged `jpeg`/`ggiraph` source builds die on headers the CLT
does not ship - one such failure used to wipe the whole project library
through renv 1.2.4's rollback (6.10). `qgraph` is Suggests-only in
magpie, but the real dependency `m4fsdp` sits transitively behind
`jpeg`, so full runs hard-need this step. Autotools only - students
hold just the CLT (no cmake), and CI measured that a cmake-built
libjpeg-turbo links with an `@rpath` install name that package loads
then refuse (dlopen), while the autotools builds carry absolute install
names that load fine. Sandbox children read the seeded tree with the
generated profile unchanged (measured, no profile change, schema NOT
bumped). The prefix is harness-overridable through
`MAGPIE_R_LIBS_PREFIX`. gfortran detection ASKS R, it never guesses an install dir:
`magpie_r_fc()` runs `R CMD config FC` in one `Rscript` call, keeps the
first whitespace-separated token, and prints it only when it is
executable (absolute path: `file.access(p, 1)`; a bare name is resolved
with `Sys.which` first, same test). `magpie_have_gfortran()` is
"R's FC resolves" whenever `Rscript` exists - R's own FC is the only
test that matters, and a PATH-provided gfortran is covered because FC
then resolves through `Sys.which`. With no `Rscript` yet (this step runs
BEFORE `magpie_step_r`) it falls back to the plain probes: `gfortran` on
PATH, `$MAGPIE_GFORTRAN_DIR_NEW/bin/gfortran` (default `/opt/gfortran`)
or the legacy `$MAGPIE_GFORTRAN_DIR/bin/gfortran` (default
`/usr/local/gfortran`). Both are variables so the harness can fake the
pkg dirs - `MAGPIE_GFORTRAN_DIR_NEW` joins `MAGPIE_GFORTRAN_DIR` on the
harness-overridable constants. Rationale (2026-11, feed `Pangolin317`):
the step looped on every fresh Mac - `gfortran-14.2-universal.pkg`
installs into `/opt/gfortran`, the old probe checked PATH and
`/usr/local/gfortran`, so it reinstalled the same pkg through all three
attempts of both passes ("The upgrade was successful" every time, never
detected). Verified since: the 12.2- AND the 14.2-universal pkgs BOTH
target `/opt/gfortran` (their release notes say so, and enumerating the
12.2 pkg's payload shows all 1373 paths under `./opt/gfortran/`), while
`/usr/local/gfortran` is what the superseded 6.x-era pkgs used - so
there is ONE pinned pkg (14.2, no per-R-version selector) and the legacy
dir survives only as a probe dir and a profile read entry. The pkg
target is NOT on PATH by default: after skip OR install,
`magpie_register_gfortran` puts the FC's own bin dir (`dirname` of the
resolved FC) in the rc + this run's PATH, falling back to the bin dir
that actually holds the probed gfortran (`$MAGPIE_PKG_GDIR/bin` - this
run's pkg target, `$MAGPIE_GFORTRAN_DIR_NEW` - then the legacy tree), or
renv compiles and the sandboxed children never find gfortran.
Download `setup-dl-<name>.pkg` -> `magpie_sudo_warm` ->
sha re-check right before `sudo installer -pkg ... -target /` (root
never reads a file that changed after verification) -> remove the
download. Checksum mismatch blocks BEFORE any sudo call. GAMS macOS
uses the same helper. Each attempt logs the pkg and its FC target
(`magpie_log` only); when the installer reports success and the FC still
does not resolve, the body returns 1 after ONE diagnostic log line
combining `fc=$(magpie_r_fc)` with one-line `ls` listings of BOTH
`$MAGPIE_GFORTRAN_DIR_NEW/bin` and `$MAGPIE_GFORTRAN_DIR/bin` - the
feed's 25-line tail then shows the machine's real state instead of three
identical `installer:` stanzas. The magpie-profile read list names BOTH
gfortran folders via those two variables, each listed once it exists
(6.7).

### 6.5 TinyTeX + tex PATH

Skip only when a working tex exists: `magpie_texbin()` output
non-empty (`command -v tex`, else the first TinyTeX bin dir holding an
executable tex - it searches `$HOME/Library/TinyTeX/bin/*/` then
`$HOME/.TinyTeX/bin/*/` on EVERY OS: `tinytex::install_tinytex()`
installs under `~/Library/TinyTeX` on macOS, under `~/.TinyTeX` on
Linux). A bare TinyTeX DIRECTORY
is NOT enough - a run killed mid-install left exactly the old feed's
permanent `FAIL tex not found` state; with no usable tex anywhere the
heal loop `rm -rf`s BOTH roots (`$HOME/Library/TinyTeX` and
`$HOME/.TinyTeX`) and the install reruns.
`magpie_texbin()` / `magpie_register_tex()` from the old scripts: the
registered dir goes through `magpie_rc_add_path` (adjacency-checked rc
line + export into this run) so the checks and the gate see tex
without a new terminal.

`magpie_tinytex_body()` REFRESHES tinytex before installing anything:
one `Rscript` call runs `install.packages("tinytex", repos = CRAN)`
with no `lib=` - the refresh lands in the user/default library, which
is first in `.libPaths()` and shadows any ancient framework copy - and
a SECOND `Rscript` call gates on `packageVersion("tinytex") >= "0.46"`
(`quit(status = 1)` below; it also fires when the refresh failed and
tinytex is simply missing) before running `tinytex::install_tinytex()`.
Rationale (2026-11, feed `Pangolin317`): her machine carried a tinytex
so old it still fetched `yihui.org/tinytex/TinyTeX-1.tgz` - a 404 since
the prebuilt releases moved to GitHub; 0.46 is the version floor whose
`install_prebuilt` uses the GitHub-aware downloader. The gate needs its
own call because `Rscript` exits 0 even when `install.packages` fails.
The body's output is NEVER silenced (no `>/dev/null 2>&1` anywhere -
the swallowed `install.packages` diagnostics are exactly what hid the
failed update from the feed): everything flows into the run log, and a
gate failure returns non-zero so `magpie_retry 3` and the pass-2 model
drive the retries like for every other step body.

Reactive old-R verdict (I20, macOS only): when the body has failed AND
`magpie_r_old_line()` finds an R whose major/minor is below the
`R_VERSION` pin, the step fails with `your R <found> is older than the
course R <pin>` INSTEAD OF `TinyTeX install` - that old R pulls tinytex
from CRAN's macOS `contrib/4.<minor>` binary tree, and the 4.3 tree's
tinytex (0.57) fetches the removed yihui.org `TinyTeX-1.tgz`, so the
404 is deterministic: pass 2 reproduces it and the post honestly reads
`(twice, reproducible)`; retrying can never help. The floor is DERIVED
from the pin (integer tests on its major/minor, bash 3.2, no `sort -V`
- unreliable on BSD sort), never a literal. Before the failing call
(`magpie_fail` exits, so the lines must go through `magpie_say` first,
pass 2 only - pass 1 just retries) the student is told not to delete
blindly: `remove that R and rerun this file - it installs R <pin>
itself:`, `sudo rm -rf /Library/Frameworks/R.framework`, the resolved
`command -v Rscript` path, and what is lost
(`(packages installed with that R go away too; your course folders are
untouched)`). This is never a check floor: 4.5.x machines that pass
must pass untouched, and Linux keeps today's verdict byte-for-byte -
its R comes from apt and removing it would leave no R at all (the
script cannot install R there either).

### 6.6 GAMS + licence

Pinned download per OS/arch (see 4). Linux: self-extractor run inside
`~/gams` with the sha256 RE-checked right before the exe runs; x86_64
only (ARM-WRL = clean feed-reported failure verdict, by design). No
gamsinst. macOS: `sudo installer -pkg`. GAMS PATH registered via
`magpie_rc_add_path`. `magpie_gams_sysdir()` locates the GAMS SYSTEM folder -
the binary's home and where GAMS reads `gamslice.txt`. Resolution is
ONE path for everything (`magpie_find_gams`, PATH first; a symlink
resolves to its real target ON EITHER OS with `magpie_realpath` - no
`readlink -f`, which macOS lacks before 12.3 - so the folder that
really holds the binary is the one holding the gamslice GAMS reads and
the one the profile grants), so the probe, the licence write and the
sandbox run-path
never see different binaries. Without a resolvable binary Linux falls
back to the pinned `~/gams/gams*_linux_x64_64_sfx` folder, macOS to
the pkg framework folder `MAGPIE_GAMS_FRAMEWORK_DIR`
(`/Library/Frameworks/GAMS.framework/Resources`).
Licence: the course `gamslice.txt` goes into `magpie_licence_dir()` -
the system folder on Linux; on macOS the framework folder WHILE it
holds a `gamslice.txt` (the I12 machine showed such a gamslice outranks
the user data dir - precedence unverified on a real Mac, the
post-write probe is the safety net), else the user data dir
`~/Library/Application Support/GAMS` (student-owned folders get dir
mode 700). One shared banner probe (`mktemp -d` scratch, never in the
folder the script stands in) plus the embedded gamslice decide, in THIS
order: (1) probe - no scratch dir -> temp-folder warning + return;
(2) classify the banner ONCE into `bad` (`demo|expired`,
case-insensitive), `course` (carries `MAGPIE_COURSE_LICENSEE`),
`foreign` (`license is valid|licensee`) or `unknown` (empty/odd
banner), plus `noprobe` when there is no binary to ask. DEMO/EXPIRED
WORDING OUTRANKS `Licensee` / `license is valid` - the real demo banner
reads "Licensee: GAMS Demo ..." AND "The installed license is valid.",
so those two phrases alone must never keep it (this is the 2026-11
trap). Here that is deliberately STRICTER than check 8, which ranks an
embedded course licensee name above demo wording: this step may rewrite
the file, so a banner that mentions demo or expiry is never trusted -
not for the decision and not in the post-write verify (a valid licence
naming the course AND calling itself a demo therefore FAILs the verify
here while check 8 PASSes it). (3) WITHOUT an embedded gamslice:
`course`/`foreign` -> log + return, anything else -> the
`magpie_licence_available` warning. (4) WITH one, the embedded text is
authoritative: a file that already equals it byte for byte is NEVER
REWRITTEN - for every state (no `.bak` clobber, no false feed line, no
sudo prompt per run; an `unknown` banner logs "course gamslice in place
but gams banner unreadable" and the check ladder reports the real
problem). `foreign` -> KEPT untouched (trade-off: a foreign gamslice
missing magpie's solvers only shows mid-run - the full run is the check
then; check 8 PASSes it with a tell-the-TA note); `course` -> "already
in place"; `bad`/`unknown`/`noprobe` -> write it (file mode 600), a
different previous copy kept as `gamslice.txt.bak` + feed line
`replaced non-course gamslice.txt`. An EXPIRED licence is `bad` whatever
its owner, so an expired course licence is replaced too.
An unwritable target folder (root-owned /opt GAMS, the macOS
framework - the old "never write the framework dir" rule is reversed)
goes the sudo way: `sudo cp` old to `.bak`, `sudo tee` the new file,
`sudo chown "$USER"`, plain `chmod 600` - credentials are warm while
this step runs (before `magpie_stop_keepalive`), the student owns the
result; a sudo that cannot write feeds "licence dir not writable"
(tell the TA, never rerun). The staged licence file is written `0600`
and removed after a successful `sudo tee` (`tee` copies, no `mv` hands
it over, so the copy in `TMPDIR` would survive the run). After a write
the step RE-PROBES the same binary on BOTH paths: banner with
`demo|expired` wording or without the course licensee -> FAIL "course
gamslice rejected by gams - tell the TA" + feed line - botched or
already-expired teacher fill-ins and wrong-target writes land here
honestly, never as a mysterious "licence missing" below. With NO embedded gamslice the
existing file is never touched; a missing GAMS folder
yields the "rerun" note + feed line. `magpie_licence_embedded()`
decides SILENTLY whether the teacher pasted real text (a blank
heredoc counts as NOT embedded);
`magpie_licence_available()` warns + feeds ONCE per run (cached in
`MAGPIE_LIC_MISSING` - the early placeholder check and this step share
one warning). A missing licence dir is created on the plain path; an
EXISTING dir that refuses writes goes the sudo way (above) - not the
old warn-and-skip. Whenever
`MAGPIE_COURSE_LICENSEE` is set, the checks demand that licensee in
the GAMS banner - embedded or not (see 8). GAMS reads the file from
there - no license env
var anywhere.

### 6.7 magpie-profile + sandbox gate

`~/.config/nono/profiles/magpie-profile.json`, extends
`["nolabs-ai/opencode"]` (extends resolves the pack-qualified profile
name - the bare `"opencode"` fails validation on 0.81.0);
`meta.description` carries the `MAgPIE course` marker
plus the `MAGPIE_PROFILE_SCHEMA` version (bumped whenever the generated
content changes - the marker identifies the file as ours, see below;
`10` added the modern gfortran tree, `11` moved the `read_file`
script/handle entries into the `~/setup-magpie` work dir below, `12`
resolves the GAMS sysdir like the licence step does (symlink followed,
on macOS too), lists it on macOS as well, grants a sysdir under `$HOME`,
and derives the framework grant from `MAGPIE_GAMS_FRAMEWORK_DIR`).
Read list: Linux `$HOME/gams` + `$HOME/.TinyTeX`, plus one extra entry
when `magpie_gams_sysdir()` reports a GAMS folder OUTSIDE `$HOME/gams`
(any PATH install, symlink already resolved to its real folder - but a
resolved sysdir that IS `$HOME` ITSELF is never listed on either OS:
the sandbox must not read the home); macOS
`/Library/Frameworks/GAMS.framework`, `/Library/Frameworks/
R.framework`, BOTH gfortran trees - `$MAGPIE_GFORTRAN_DIR_NEW`
(`/opt/gfortran`, the target of the pinned pkg and where a modern R's FC
plus its `f951`/run-time libraries live) and the legacy
`MAGPIE_GFORTRAN_DIR` (`/usr/local/gfortran`, the 6.x-era tree) - ,
`$HOME/Library/TinyTeX`,
`$HOME/.TinyTeX`, the licence dir, plus one extra entry when
`magpie_gams_sysdir()` resolves a GAMS folder OUTSIDE the framework
tree - a sub-tree of `$HOME` is granted like the TinyTeX trees above
(a `~/Applications/GAMS54` install works in the sandbox), only `$HOME`
ITSELF is never listed (schema 12; the framework grant already
covers `Resources/` - the gams the sandbox runs and the gamslice the
licence step may write there; a sysdir that IS the licence dir dedupes
against its entry; a sysdir that IS the framework ROOT or sits below it
is dropped too, so a binary directly inside `GAMS.framework` cannot
grant that root twice). An optional read folder is listed
only when it EXISTS on disk - validation rejects a policy path that is
missing (`~/.TinyTeX` stays absent when apt provides texlive, the macOS
licence dir when no licence is embedded, the pkg framework/gfortran
folders when a tool came from elsewhere or is a generation older than
the other tree). Only
the GAMS framework root is literal (existence aside): it is DERIVED
from `MAGPIE_GAMS_FRAMEWORK_DIR`
(`%%/GAMS.framework/*` + `/GAMS.framework`, so an overridden layout
keeps its grant) and `magpie_install_gams`
on macOS succeeds only with that folder present. R must be VISIBLE in
the sandbox, not only executable: apt R keeps `Renviron` and the base
library under its home (`/usr/lib/R`), the course stack under a
site-library - nono's default groups cover neither, and the 2026-11
gate died with `cannot find system Renviron` -> `FAIL R`. So whenever
`Rscript` is on PATH, the read list also holds `R.home()` and every
`.libPaths()` entry (queried unsandboxed while building the profile,
skipped silently without R; existence-gated like all optional
folders; entries under an already-listed folder dedupe, e.g. the base
library under `R.home()`). Candidates are added by a helper that keeps
its OWN IFS save/restore pair - never the builder's - and the step
must end with IFS byte-identical to the default it started from:
mac-bench r1 had the nested helper clobber the shared save, the
builder restored a newline-only IFS for the rest of the run, and that
silently killed the gate's caffeinate prefix. The R home's `etc/`
entries (`Renviron`, `ldpaths`, `repositories`) are SYMLINKED files
into `/etc/R` on Debian/Ubuntu, and a grant does not follow links out
of its tree - so the profile must name the physical folder behind
`$R_HOME/etc/Renviron` (without `Renviron`'s `EDITOR` R dies inside the
sandbox at `utils` `.onLoad`, which is what produced the 2026-11
`FAIL R older than 4.3`). Asking R is not enough: that is one call whose
failure is invisible (`2>/dev/null`, empty answer), and two bench runs
rebuilt the profile without the entry, after which every sandboxed R
died on `ldpaths: Permission denied` and the gate ended at the tell-the-
TA
verdict (I23). The known folder is therefore granted **by name** when it
exists (`MAGPIE_R_ETC_DIR`, `/etc/R`), R's own
(`dirname(normalizePath(...))`) answer is added as well for layouts that
keep it elsewhere, and an empty answer is logged instead of passing
silently. On
non-symlink layouts (macOS framework) it resolves inside the R home
and dedupes away, and no `/etc/R` means no extra entry. Whether the
installed profile really carries that entry is a gate machine fact
(`gate sandbox-r-etc: yes|no|unknown`, where the folder exists), because
the failure it prevents is indistinguishable from a dead feed. Source builds get the compiler trees: the `/usr/bin`
gcc/g++/gfortran drivers are covered by nono's system groups, but they
posix_spawn `cc1`/`cc1plus`/`f951` from `/usr/libexec/gcc`, link via
`collect2` from `/usr/lib/gcc`, and every compile reads `/usr/include`
- all outside the groups (verified by a denied `posix_spawn` inside a
plain pack-profile sandbox, which cost 73 of 282 start.R packages).
The read list therefore also holds `MAGPIE_TOOLCHAIN_DIRS`
(Linux: those three) / `MAGPIE_TOOLCHAIN_DIRS_DARWIN`
(`/Library/Developer/CommandLineTools`), existence-gated and
harness-overridable. `MAGPIE_DPKG_DIRS` (`/var/lib/dpkg`) joins on
Linux: `start.R`'s requirements check probes system packages with
`dpkg-query`, and an unreadable status DB reports every system
library as missing. The `tools::R_user_dir()` trio (Linux
`~/.cache/R`, `~/.local/share/R`, `~/.config/R`; macOS
`~/Library/{Caches,Application Support,Preferences}/org.R-project.R`,
helper `magpie_r_user_dirs`) is READ and WRITABLE: packages cache
there AT LOAD TIME (`gdtools`' font cache inside `ggiraph`'s lazy
load is the 2026-11 example). Like the madrat/renv caches these
folders are created by `magpie_register_caches` before the profile
step, so the write entries can stay literal; read entries follow the
usual existence gate. On both OSes the read list also
holds the two data folders,
and the write list holds `$MADRAT_MAINFOLDER` (`$HOME/.madrat`) +
`$RENV_PATHS_CACHE` (`$HOME/.cache/R/renv`) + the `magpie_r_user_dirs`
trio (literal - `magpie_register_caches` has created them by then).
The full run downloads
input data into the run folder (`gms::download_distribute`); the
madrat mainfolder is the pinned cache for any madrat read, the renv
cache fills on renv restores.
The folders are created by `magpie_register_caches` before any
sandboxed child runs (write rules need existing paths). `nono profile
validate` must pass before install; on failure nono's message goes to
the setup log, followed by the rejected candidate as ONE extra log line
(`tr '\n' ' '`) - a bare "failed validation" would leave whoever reads
the feed blind, and the candidate must not be 60 lines: the failure post
carries the last 25 log lines, and a multi-line dump would push the real
diagnostics out of that tail. Nothing is written to a side file.
An existing file: identical - kept;
different but carrying the `MAgPIE course` description marker - stale
output of an older script version: replaced, old copy kept as `.bak`;
different WITHOUT the marker (hand-made or edited): kept untouched
(delete it to regenerate). After the checks are green and the
keep-alive is stopped, the gate reruns the checks inside the sandbox:

```
nono run --profile magpie-profile --allow-cwd -- env MAGPIE_CHECK_ONLY=1 \
  [MAGPIE_NO_COURSE_LICENCE=1] [SDKROOT=<pinned SDK>] PATH=<texbin>:$PATH \
  MADRAT_MAINFOLDER=... \
  RENV_PATHS_CACHE=... RENV_CONFIG_INSTALL_TRANSACTIONAL=false \
  MAGPIE_REPORT_FILE=<original file name> \
  bash <thisfile> --check-only
```

The bracketed words appear only when active: licence-free mode (2)
spells its declaration and the SDK pin (6.9) spells `SDKROOT` the way
PATH and the cache folders are, so the child's state is visible in the
call - a demo licence can never FAIL the gate on a declared
licence-free machine, while a student's gate call stays byte-identical.
The env list also spells `MAGPIE_REPORT_FILE` (9): the child's own
"sandbox check result" post must carry the same trailing `file=` field
as the parent's posts, and after a 9P relocation the child's `$0`
would name only the relocated copy (always named `setup-magpie.sh`).
`--allow-cwd` silences nono's interactive "Share cwd read+write?" prompt
(the gate's cwd is `~/magpie`; without the flag students would have to
answer, and the full run's piped answers would hit that prompt instead
of start.R). The profile additionally lists, via `read_file`, the two
files the sandboxed child must read by absolute path while `$HOME`
itself is unreadable there: the script (`$MAGPIE_SELF` - the child
re-executes `<thisfile>`, and this is how the 2026-11 run died with
exit 126 `Permission denied` after saying yes), and the course handle
file `$MAGPIE_HANDLE_FILE` (without it the check block reports an
empty code name). Each entry only appears when the file exists;
`magpie_init_handle` reads it tolerantly (`cat 2>/dev/null || true`,
fresh handle on empty/unreadable) so a stale profile can never leak a
`cat:` error into the checks. Moving the script regenerates the
profile through the marker check.

**9P relocation.** Students run
`bash /mnt/c/Users/<name>/Downloads/setup-magpie.sh` from `$HOME`; WSL
mounts Windows drives via 9P (`stat -f -c %T` -> `v9fs`) and Landlock
cannot enforce there reliably: nono warns for every `/mnt/c` policy
path and reads may be denied at random. Early in `magpie_entry` (the
non-check-only branch) `magpie_native_self_copy` checks the
filesystem type of `$MAGPIE_SELF`: for `v9fs`/`9p` it copies the file
to `~/setup-magpie/self/setup-magpie.sh` and re-points `MAGPIE_SELF`
there, so every sandboxed step - the `read_file` entry, the gate
child, the pass-2 re-exec - uses a native path and no Windows
username ever enters the profile or the feed. The Downloads original
stays untouched and is re-copied on every fresh run (edit-and-rerun
works); a rerun whose script is already native, and any system where
`stat -f` fails or reports another type (macOS: `apfs`/`hfs`), skip
the copy silently. The teacher's copy of the script holds the feed
credentials and the licence, and 9P sources are world-readable under
the usual 022 umask: the folder is forced 700 and the copy 600 on
EVERY relocation (`cp -f` recreates the file, so a one-time chmod would
not survive reruns). A failing folder creation or copy (rare - the
target sits in `$HOME`) keeps the run non-fatal, leaves `MAGPIE_SELF`
on the Windows path and logs exactly one line, so the failure post's
log tail explains the nono warnings that follow. The relocation is
silent on screen (one log
line) - the student never sees a 9P warning.

The call runs in a subshell whose combined output is appended to
`"$HOME/setup-magpie/setup-log.txt"` (`>>` + `2>&1`, exit code checked
directly): neither the child's output nor anything nono itself prints
(its version, pack and capability dump through `Applying sandbox...`)
reaches the screen - the parent has already printed the check block, so
a tee would only duplicate it and show the child's greet line and
nono's banner for the student. On a green gate the parent prints one screen line
"OK: sandbox check passed"; a failing gate goes through the retry +
pass-2 model, whose failure verdict posts the results + log tail to the
feed.
The child: greet + checks only, feed label "sandbox check result",
exit code = checks result, no lock/sudo/log-file/installs -
recursion-proof. The work dir is deliberately OUTSIDE the profile, so
the child cannot read the full-run marker there: the child's checks
print no full-run line (the parent already verified the marker after
the gate; the child's marker check stays silent and cannot FAIL on it).

### 6.8 magpie clone

`magpie_clone_body` / `magpie_clone_ok` / `magpie_clone_magpie` from
`magpie-opencode.sh` 6.9, incl. foreign-dir / foreign-origin guards and
the own-file allowlist - now the SAME list in both scripts, since both
share `~/magpie` and neither may block the other's clone. The entry
sweep (2) has already moved or removed most legacy names before the
guard runs; the allowlist stays as the second line for leftovers the
sweep could not delete, so it still covers magpie-opencode's
`.setup-finished` marker (tolerated, never written here), the legacy
`~/magpie` positions of this script's `setup-dl-*` downloads,
`.setup-fullrun-ok` and `.keepalive.pid`, and
`setup-help-profile.json`: the rejected-profile dump the 2026-11
distributed copies left behind - written exactly by the runs that died
at the profile step, BEFORE the clone, so a machine healing from that
failure presents it to a clone with no `.git`).
`magpie_clone_body` itself starts with `mkdir -p "$repo"`: the entry
creates no `~/magpie`, the clone is the only step that may.
Origin acceptance (`magpie_clone_url_ok`, keys from `magpie_url_key`):
a stored origin is normalized - trailing slash(es), trailing `.git`,
scheme, `user@`, scp-style `host:path` colon -> `/` - and accepted when
the key equals the configured URL's, names `magpiemodel/magpie`, or
ends in the same repo basename (a student's fork; a log line notes
"origin is ... using the existing clone"). An accepted but different
origin is kept as-is. An empty origin (removed remote) is own state:
no note, no failure - a clone that still resolves HEAD is kept, a
broken one goes to the clone body, which adds the configured remote.
Any other origin: the folder is not the clone, so it is RELOCATED
instead of failing the run (`magpie_move_magpie_aside`, issue I19 - a
2026-12-07 macOS run died on exactly this guard, clean until then, and
neither the post nor the screen said what blocked the clone). The same
recovery covers an entry outside the allowlist (the shared guard block
below stops at the first offender into `blocker`, and each script reacts
its own way), and a `~/magpie` that is not a folder at all (a plain file
cannot be listed, so the entry loop alone never sees it):

- Target `~/magpie-<YYYY-MM-DD>` (`date +%Y-%m-%d`). If that name is
  already taken - a second bad folder on one day - the time is appended
  (`-<HHMMSS>`), so a later move can neither overwrite the earlier one
  nor land inside it.
- The move is the whole recovery: nothing is deleted, the student's
  content stays where it was moved to. Only a FAILED move keeps the old
  hard fail, byte-identical message ("magpie folder exists but is not a
  magpie clone - move it away or delete it"), with `mv`'s own error in
  the log: a folder that can be neither moved nor cloned over must never
  be trampled.
- The student sees one line ("your old ~/magpie folder was not the
  magpie clone - it is now ~/magpie-<date>, you can delete it when you
  no longer need it") - the move must never be log-only. The precise
  reason goes to the log (`origin <url>`, `unexpected entry <name>`,
  `not a folder` - the diagnostics the Ferret576 post was missing), and
  the milestone posts one feed line, `setup: moved non-clone magpie
  folder aside` (same shape as `setup: replaced non-course gamslice.txt`).
- Untouched, as before: an allowlist-only folder clones IN PLACE with
  its leftovers standing, and an interrupted clone (acceptable origin,
  HEAD unresolved) heals. Neither path ever produces a dated folder.

`magpie-opencode.sh` shares the guard block but keeps refusing: it only
launches, it does not clone, so it never moves a student folder (its
spec 6.9).

### 6.9 macOS SDK pin (I16)

Beaver430 (macOS 26.6.2, Apple Silicon): several Command Line Tools
SDKs installed, `xcrun --show-sdk-path` resolving to the newest
(`MacOSX27.0.sdk`), and linking against it died with `ld: tapi error:
malformed file ... unknown architecture arm64e.x1-macos` on the SDK's
`.tbd` files. The full run then died in renv with `failed to install
"S7", "bslib", ...` (the list is whatever was compiling at that
moment): binary-supplying packages never hit this - it bites exactly
when source compilation happens. Fixed script-side; the student must
not export `SDKROOT` by hand. An export made anyway needs no special
case: the default probe runs with it (a healthy value passes the
probe and survives untouched), and only an adoption overwrites it.

`magpie_mac_pin_sdk`, macOS only, ONE call site in the setup path:
right after the clone, before the checks - the checks' R library probe
is the first process that could trigger a compile and every sandboxed
child comes later; the check-only child never reaches the function at
all (it must not compile or write). Behavior:

- Probe: compile+link `int main(void){return 0;}` with the default
  `cc` (sources under the work dir, folder removed afterwards). Links:
  log one line, change nothing - the common case, healthy machines pay
  only the probe.
- Link fails: log the failure with a trimmed tail (5 lines) of the
  probe output - so future FAIL uploads and `setup-log.txt` explain
  the run - then walk `$MAGPIE_MAC_SDKS_DIR` (`/Library/Developer/
  CommandLineTools/SDKs`, harness-overridable like the toolchain dirs)
  for `MacOSX*.sdk` newest-first (lexical `sort -r`), probing each
  with `SDKROOT=<sdk>`. First SDK that links is adopted: `SDKROOT`
  exported, `MAGPIE_SDK_PIN` set to the chosen path, the adoption
  logged, and one short `magpie_say` line ("a damaged macOS SDK was
  bypassed - tell the TA"). It is said, not just logged: a student who
  later runs `start.R` by hand hits the damaged SDK again (the pin
  lives in this script's process tree only), and a silent bypass would
  read as flaky.
- No SDK links: log loudly (the same probe tail sits right above in
  the log) and continue unpinned - never `magpie_fail` here; the run
  itself still fails, but the log now says why.
- A second call is a no-op (`MAGPIE_SDK_PIN_DONE`); non-darwin returns
  before the probe touches anything.

Auto-detect + pin, not a hardcoded `SDKROOT`: which SDK is damaged -
and which are installed at all - differs per machine, and pinning a
fixed version would break every healthy machine instead of fixing one
broken one. No profile grant changes: the whole CLT tree is already
granted via `MAGPIE_TOOLCHAIN_DIRS_DARWIN` (6.7), so an SDK swap stays
inside granted paths and `MAGPIE_PROFILE_SCHEMA` does NOT change. The
pin reaches the sandboxed children the way `licmode` does: both
`nono run` call sites spell `SDKROOT=<pin>` into their explicit env
list whenever `MAGPIE_SDK_PIN` is set (6.7, 6.10). What the probe
decided also rides along in every failure post
(`sdk pin: adopted <path>` / `sdk pin: no installed SDK links -
continuing unpinned` / `sdk pin: default toolchain links`, 7):
the decision itself lives in a local log the student has to send first,
and without it a mac failure cannot be read as "the pin worked", "the
pin never fired" or "nothing linked at all" - three outcomes, three
distinct lines, so an unpinned broken machine never prints as healthy.

### 6.10 full default run (sandboxed)

Runs after the gate, before the verdict. `MAGPIE_SOLVE_UNTESTED` (set by
the checks, 8, when licence-free mode met a demo banner): the licence,
not the flag, keeps the solve away - screen note `No course licence: the
solve is not tested - checking the R libraries instead`, feed "setup:
full run not tested (course licence absent)", return 0 with no marker,
no hour announce and no "full run start" post. What this machine can
still prove is that start.R's entry packages load in the sandbox, so the
readiness gate below runs IN PLACE OF the solve - same announce, same
bounded repeat repair, and the same gate verdict the step below reads out (honest
about the cause, not a fixed sentence). The branch sits BEFORE the
escape hatch below, so a CI run combining `MAGPIE_FULL_RUN=0` with the
mode still reaches the gate instead of skipping everything - and before
the marker short-circuit too: a machine that once solved under-claims,
the marker is neither rewritten nor removed.
`MAGPIE_FULL_RUN=0`:
screen + feed note, return 0, no marker. Skip when the marker
`~/setup-magpie/.setup-fullrun-ok` (contains the run folder path
relative to `~/magpie`, e.g. `output/default_...`; the step verifies
`~/magpie/<that relative path>`) points at a folder that still
holds all verification artifacts. A kill marker
`~/setup-magpie/.setup-fullrun-killed` (I14, written by a killed attempt
below) and the run NOT yet green: the step first advises on screen
(`The previous full run was killed (out of memory) - close other
programs before this run; on WSL the memory comes from Windows, so free
it there`), feeds "setup: WARNING previous run killed (memory)" and
deletes the marker - exactly one warning per kill, always BEFORE the
hour is promised. A marker-satisfied green short-circuits above this,
so a green machine is never nagged and the marker survives there.
Otherwise a sandboxed attempt (macOS
wrapped in `caffeinate -is`; one sanctioned fresh-R retry below):

```
(cd ~/magpie && nono run --profile magpie-profile --allow-cwd -- \
  env MADRAT_MAINFOLDER=... RENV_PATHS_CACHE=... \
      RENV_CONFIG_INSTALL_TRANSACTIONAL=false \
      PATH=<gamsdir>:<texbin>:$PATH MAGPIE_REPORT_FILE=<original file name> \
      [SDKROOT=<pinned SDK>] \
  bash -c 'cd "$HOME/magpie" && \
           Rscript start.R runscripts=default.R submit=direct')
```

That run PATH (resolved gams dir + tex bin + login PATH, in that order)
comes from ONE helper, `magpie_run_path`, used here and by the licence-
free gate call, so the run and the gate can never disagree about where
gams and tex live. The bracketed `SDKROOT` word appears only when the
SDK pin (6.9) adopted an SDK - both `nono run` call sites spell it the
same way, from the same `MAGPIE_SDK_PIN` (children get an explicit
env list, so the parent's export alone would not reach them); the
entry-captured `MAGPIE_REPORT_FILE` (9) rides both env lists for the
same reason, so a post made inside a sandbox still names the original
download. The macOS `caffeinate -is` wrap is applied by the
helper FUNCTION `magpie_caff` (`caffeinate -is "$@"` there, plain
`"$@"` elsewhere) - never by a word-split string prefix. Splitting
depends on IFS, and a real host can hold none at gate time: mac-bench
r1 ran the split prefix as ONE command word ("caffeinate -is: command
not found", 127) and the gate died instantly.

Feed "setup: full run start" before, heads-up "about an hour, keep the
laptop plugged in and awake" (a first run restarts R once - see below) -
but only AFTER the readiness gate below has proven the library loads.
**Readiness gate (I11).** Before that announce, sandboxed probe (same
nono invocation and env as the run, helper `magpie_sandboxed_run`):
`cd ~/magpie` and one `suppressMessages(library(x))` per package of
`MAGPIE_GATE_PROBE_PKGS` (I21, below), every unloadable package
reported by name on a `[MAGPIE-GATE-UNLOADABLE] <pkg>` line, no
installs inside the probe. The old two-package probe
(`lucode2`, `gms`) PASSED all four Lynx631 runs of 2026-12-10 whose
full run then failed its own `fixDeps` - certifying only the entry
packages proved the wrong thing (I21). On a fresh clone the project
`.Rprofile` bootstrap (hydrate rmarkdown, then all) executes INSIDE
this probe session - the probe does not replace the initial hydration,
it runs it earlier, where a failure costs minutes, not an announced
hour (observed: a library holding `piamenv` but not `gms` never
self-heals - the bootstrap fires only on an exactly-renv library, the
piamenv rescue only below 0.5.5 - and `start.R` then dies 7 s in on a
`gms::getLine` prompt: `loadNamespace ... no package 'gms'`). The
hydrate can take tens of minutes, so it is announced first:
`magpie_say_progress "R packages" "about 10-30 min, just wait"` -
never a silent long wait. Probe fails: the unloadable directories the
probe named are pruned first (I21, below), then exactly ONE repair per
gate CALL, mirroring the `.Rprofile` bootstrap - hydrate `rmarkdown`
first (only this order catches Rmd-file dependencies), then all, both
`prompt = FALSE` - then re-probe. One repair per call is genuinely
enough in itself: a hydrate with no `packages` argument is not a copy
step that gives up on anything it cannot copy - it queries the
repository and installs what it could not hydrate (verified against
renv 1.2.4: with no reachable repository it prints
`Resolving missing dependencies ...`, tries
`<repo>/src/contrib/PACKAGES`, then names the packages it could not
install). The pre-I18 conclusion drawn from that, "never a second
repair - a second pass would repeat exactly those failing downloads",
no longer holds once installs are non-transactional (I18, below):
every pass KEEPS whatever compiled, and the gate exploits that with a
bounded repeat loop.
**Bounded repeat repair (I22).** The steps call the gate through
`magpie_r_library_gate`, which repeats the probe-repair-reprobe call
above while each pass measurably improves. One repeat cycle shares ONE
child log: it is truncated once per CYCLE (not per pass), and every
child command of every pass is delimited by a
`--- gate pass <n> / <probe|repair|reprobe> ---` marker line - a
verdict can quote any pass, and the last-5 detail below naturally
quotes the pass closest to the failure. Progress signal, derived from
text the pass already prints (zero extra R calls - the re-probe is
part of every call): the set of packages the re-probe still reports
unloadable, and from pass 2 on the install-failure names the repair
prints (renv's not-installed entries and `failed for package 'X'`
lines - mostly dependency packages, so that set can shrink while the
load set only catches up - which is why the load set alone is not the
whole signal). A pass earns the next one only when one of the two
sets became STRICTLY smaller than the previous pass's; the first pass
that improves nothing ends the loop, as do the hard caps:
`MAGPIE_GATE_MAX_PASSES=3` repairs per cycle (measured, Lynx631: five
failing source compiles cleared across exactly three persistent
reruns, every later rerun changing less) and
`MAGPIE_GATE_TIME_BUDGET=2400` s per cycle - a number starts below two
announced passes' worth of the promised "10-30 min", because many
students simply close the laptop rather than watch a "just wait" line
forever (17 corpus uploads end mid-run with no report). The budget
caps the loop, not a hung pass: no portable per-command timeout exists
on macOS, and one long pass was already the accepted worst case. A
repair exiting non-zero never repeats: that path ends inside the call
without a re-probe, so its progress signal does not exist. Every extra
pass announces itself and names what is left:
`repair pass <n> of at most 3 - what is left: <packages>`.
Still failing: `magpie_step_failed <the gate verdict>` (below) - the
STANDARD retry pass (a feed outage is often
transient; pass 2 skips the finished steps through their markers, so it
costs one more gate run), and only pass 2's failure is the verdict.
Either way this happens BEFORE the run is announced, so no
`full run start` upload ever misleads the feed, and a pass-2 re-entry
cannot announce the hour twice: the marker short-circuit at the top of
the step covers a run that already finished. No OS branches, no
repo/env changes (the failing `bin/macosx/...` PACKAGES URL in that
crash is benign macOS binary-tree noise).
**Probe and prune: the library the run needs (I21).** The gate
certifies what the RUN loads, not just what start.R loads first. The
probe loads the entry packages `lucode2` and `gms` plus the measured
failing set `luplot`, `luscale`, `m4fsdp`, `madrat`, `magpie4`,
`mrcommons`, `remulator`, `data.table` - the seven fixDeps could not
install and the one whose `dyn.load` killed the run itself on Lynx631
(2026-12-10); one `suppressMessages(library(x))` per package is cheap
(loading, not compiling), and no package on that list is optional for
the default run. The set is ONE constant, `MAGPIE_GATE_PROBE_PKGS`, so
probe and prune can never drift apart. A non-transactional install
leaves a class renv cannot see: a package DIRECTORY that exists but
cannot be loaded counts as installed forever and is never reinstalled -
each hydrate then repairs around it in vain. So a failing probe first
runs `magpie_prune_unloadable_packages`: it removes the library
ENTRY of every package the probe just named unloadable, and the next
hydrate reinstalls it. That entry is a directory on macOS and a
**symlink into the renv cache on Linux** (both measured on bench,
2026-12-16, where matching only directories left the prune inert and
the student saw the tell-the-TA verdict twice), so both shapes are
matched; `rm` on a symlink unlinks it without following it, so the
cache itself is never the thing deleted. Scoped as strictly as the
00LOCK sweep: unsandboxed in the PARENT, `find` hands its paths
straight to `rm` (`-exec ... +`, never a shell re-read), nothing is
descended through, and only entries named exactly like a probed
package at the depth of real package entries
(`library/<platform>/R-<version>/<arch>/`)
are removed - deeper same-named entries belong to other packages,
and names the probe did not report are never touched even if a log
line mentions them. Each removal is one log line; nothing goes to the
screen (the next pass announces what is left). The wider probe does not
move the TA verdict: every probed package is one the run needs, so a
library that loads its entry packages but cannot load the run's own
gets exactly the verdict split below prescribes (no download failure
named: tell the TA). Like the lock sweep this runs in the PARENT:
`magpie-profile.json` is unchanged and the profile schema is NOT
bumped - the wider probe is an existing sandbox child reading already
granted paths, and the prune deletes inside `~/magpie/renv/library`
from the parent, where the lock sweep already deletes.
**What the gate says when it fails (I18).** Two failures that look
identical today - a course feed nobody can reach and a library a TA has
to look at - used to share one sentence, because the repair's own words
were thrown away: renv reports a failed install AND STILL EXITS 0
(verified against renv 1.2.4: `The following package(s) were not
installed successfully: [gms]: package 'gms' is not available` with exit
status 0), so no exit code can name the cause. The 2026-12-07 course-day
uploads show the other half: every failing machine posted only
"R library incomplete" - the cold-cache ones among them, while machines
with a populated library passed the same build - so the reason never
survives to the feed either. Three changes:

- **The gate has its own child log.** `magpie_probe_r_library` and
  `magpie_repair_r_library` `tee -a` their child into the work-dir
  `.setup-gate-child.log` (the full run's `.setup-fullrun-child.log`
  idiom) and return the CHILD's exit code (`${PIPESTATUS[0]}`), so the
  screen stays clean, the setup log keeps everything, and one searchable
  copy holds exactly this gate cycle (I22: truncated once per cycle, not per
  pass - every pass delimits itself with a marker line, so a verdict can
  still name the reason of any pass and the last-5 rule quotes the pass
  closest to the failure). When a run calls the gate more than once,
  `magpie_gate_rotate_child_log` keeps the last 400 lines of the cycle being
  replaced as `.setup-gate-child.log.prev` and logs that it did: a FAIL post
  can only quote the call that produced it, so without this the earlier
  cycle's compiler text was gone from the machine's own files (measured,
  `bench-macos-26-22-i22g431`). The kept copy stays on the machine - a post
  still carries only the current cycle. The repair is no
  longer wrapped in `suppressMessages`: renv writes its report to stdout,
  so silencing bought nothing and hid the diagnosis.
- **The post names the reason.** `magpie_gate_detail` picks the lines of
  that log matching the failure words renv and R actually print (download:
  `error downloading`, `unable to query available packages`,
  `unable to access index`, `cannot open url`, `could not resolve`,
  `failed to connect`, `timed out`; build: `compilation failed`,
  `configuration failed`, `non-zero exit status`, and - the
  non-transactional install's own signature (measured, Lynx631: `package
  or namespace load failed for 'data.table' in dyn.load(...)`) -
  `namespace load failed`), last 5 of them, cut at
  200 columns, and `magpie_fail` posts them under
  `--- R library repair lines ---` (between the run renv tail and the
  setup tail, 7) and repeats them on the screen. A positional tail cannot
  find those lines: they sit in a flood of per-package download chatter
  and renv's own summary is not the last thing it prints.
  The summary lines alone still hide the compiler's reason, which sits
  ABOVE them (I22): the section also carries `magpie_gate_build_excerpt` -
  up to 15 lines before and including the FIRST failing build of the cycle
  log, posted first inside the section, each line cut to 200 columns with
  home folders masked (`/Users/<user>`, `/home/<user>`), so the post
  carries no more about the machine than it already did. When MORE than
  one build failed (`MAGPIE_GATE_BUILD_FAIL`: one line per failed package),
  a shorter block of up to 12 lines ending at the LAST one is posted above
  it under `--- last failing build ---`, and the whole excerpt is capped at
  1800 bytes. Measured, `bench-macos-26-22-i22g431`: the post named four
  failing packages, but the line that explains them
  (`ld: library 'gfortran' not found`) sat 200 lines below the first failure
  and above the last, so a first-anchored excerpt could never show it. Section
  order is priority under the 3200-byte post budget (7): the gate section sits
  before the generic `--- last 25 log lines ---` tail, and the excerpt
  before the summary lines inside it, so the compiler excerpt outlives
  the tail when the cap bites; the screen keeps only the short summary.
- **A repair that WORKED posts too (I22).** Until now only a gate that
  FAILED wrote to the feed: a pass that healed the library posted nothing,
  so a machine that recovered left no trace of what had been broken
  (measured, Eagle178 2026-12-14 - the gate healed, the packages that had
  needed repairing were never named, and the run died of I14 minutes
  later). Each pass now compares its own probe window with its own
  re-probe window in the child log (`magpie_gate_post_repair`, called
  right after the re-probe inside `magpie_r_library_ready`) and posts the
  names that disappeared: `setup: WARNING R library repaired (pass <n>):
  <packages>`. Exactly one post per repairing pass, naming only what that
  pass fixed; a pass that fixed nothing, and a probe that passed first
  time, post nothing (a healthy machine stays silent). The call is
  reporting only - after the re-probe, never an input to the returned
  verdict - and `magpie_report` cannot fail setup. It is the data the
  healed gate used to erase.
- **Gate posts carry machine facts (I22).** A compiler line cannot be read
  as a cause without the machine it came from, so `magpie_gate_read`
  collects the facts once and `magpie_fail` prints them under
  `--- gate machine facts ---`, directly below the `System:` line: the OS
  release; on macOS the SDK `xcrun --show-sdk-path` resolves and the
  Command Line Tools version from
  `pkgutil --pkg-info=com.apple.pkg.CLTools_Executables`,
  on Linux the build/`-dev` inventory of `MAGPIE_GATE_DEV_PKGS` split into
  `gate dev:` (present) and `gate dev-missing:` (absent - what a missing
  header reads as); then R's version, its `pkgType` (BINARIES or SOURCE -
  the I22 question, since an old macOS R resolves an old
  `contrib/4.<minor>` tree), the repositories it would fetch from, and the
  renv version, from ONE `Rscript --vanilla` session (`--vanilla` so no
  project `.Rprofile` and therefore no renv bootstrap). The repair post
  above carries the same section. Only GATE posts carry it: an ordinary
  progress post stays one short line. Every fact is one short
  `gate <label>:` answer of a NAMED tool, cut to 200 columns; a tool that
  is missing or answered nothing drops its line instead of posting an
  empty label. Only tool output is posted (plus the distro label the
  `System:` line already uses) - never the contents of a course or student
  file - because everything a human may read must not be able to carry
  licence text. Collection happens in the PARENT
  shell, never inside a sandboxed child, so no profile grant is added and
  the profile schema is NOT bumped. Placement keeps the budget: the facts
  sit ABOVE the repair lines and the compiler excerpt, so under the cap the
  generic log tail is what shrinks - the facts never squeeze the gate
  section out, and are never squeezed out by it.
- **The verdict splits.** `magpie_gate_read` reads the log once and sets
  two globals: `MAGPIE_GATE_DETAIL` (above) and `MAGPIE_GATE_VERDICT`.
  When the log names a download failure, the address it failed on is
  asked again by the PARENT, outside the sandbox (`curl -m 10 -s
  -o /dev/null <repo>`, one call, only on this path): if it answers, the
  student's connection is not the problem and the TA verdict stands
  verbatim (`course R feed unreachable / R library incomplete - tell the
  TA`, because inside a sandbox a blocked path reads exactly like a dead
  link and only a person can tell those apart); if it does not answer,
  the verdict is `R package repository not reachable from this computer -
  check the internet connection and try again` - a fixable network, no TA
  needed. No download line in the log, or no address in it: the TA
  verdict, unchanged. Either branch logs which way it decided. All three
  gate call sites (normal, licence-free, crash-frame re-entry) use the
  globals; they are set in the parent shell, never through a command
  substitution, because `magpie_fail` reads the detail later in the same
  shell. On macOS with an R below the `R_VERSION` pin, `magpie_gate_read`
  also APPENDS `your R <found> is older than the course R <pin>` to
  whichever verdict it picked (I20) - the original verdict stays the
  leading line, so triage grouping and the I22 tag keyed on it keep
  matching; the hard-fail sites pass this appended verdict to
  `magpie_step_failed` / `magpie_fail`, and where that call ends the run
  the removal howto (6.5) is said first. No profile change, so the
  profile schema is NOT bumped.
- **One failed build no longer empties the library (I18 root cause +
  fix).** Cold macOS machines retried "R library incomplete" forever:
  renv 1.2.4 (the version magpie pins in its own `renv/activate.R`)
  defaults to transactional installs - one failed package build skips
  the staging-to-library migration and deletes the staged tree
  (`R/graph.R` @ v1.2.4; upstream fixed this in 1.3.0, issue #2380,
  making `hydrate()` non-transactional) - while renv still printed
  `Successfully installed N packages` and exited 0. Measured on
  mac-bench (`i18cold1`, and `i18r451` on the students' R 4.5.1):
  `jpeg` and `ggiraph` resolved to source versions newer than CRAN's
  macOS binary tree, and their builds died on `jpeglib.h`/`png.h`
  headers the Command Line Tools do not ship - then EVERY installed
  package was discarded, the probe's `library(lucode2)` failed, and
  each retry rebuilt, failed the same packages and rolled back again.
  The course therefore installs non-transactionally:
  `RENV_CONFIG_INSTALL_TRANSACTIONAL=false` in both sandboxed env
  lists plus the rc export (2), so one unbuildable package loses only
  itself - the probe loads the rest, the run proceeds, and the reason
  lines above name it for the TA. Version-independent: any platform's
  single build failure used to trigger the same wipe. On macOS the
  build-library step (6.4) also removes the two measured triggers at
  the source: with seeded headers the compiles pass and `ggiraph`
  builds (mac-bench `i18seed2`), so the repair no longer fails at all -
  the non-transactional flag then only has to keep any FUTURE single
  failure from wiping the library again. Hardware-proven on
  mac-bench (2026-12-10): with the seeded `/opt/R/arm64`, source-built
  `jpeg`/`ggiraph` compile and load (`i18force`); with the flag off,
  all other packages survive one forced failure that the default
  settings lose (`i18txn`); and on a cold `ubuntu-26.04` image - the
  students' exact build - the apt step's `-dev` list builds the whole
  263-package library green (`i18lin1`), so no Linux additions are
  needed: Linux survivors were wipe-class failures (or the older I17
  signature), which the flag absorbs.
  The run's own output goes to the log only - the R noise stays off the
screen - but it is `tee`d into the work dir child log
`~/setup-magpie/.setup-fullrun-child.log` so the step can grep its own
child output for the restart signature without log-offset arithmetic.
(Unlike the gate, which appends once with no tee: the full run needs
the searchable copy, and it never lands on screen either way.)
**Stale install locks (helper `magpie_clear_install_locks`).** First
thing inside the gate, before the announce and the probe: an
interrupted R install leaves a `00LOCK-<pkg>` directory inside the
target library, and every later install into that library then refuses
(`failed to lock directory ... Try removing ...`) - so a stale
`00LOCK-renv`, left by an earlier run of this very script killed
mid-install, blocks the `.Rprofile` bootstrap, the probe AND the
hydrate repair forever (observed, Cobra958: "failed to bootstrap
renv", and every later rerun failed the same way - nothing in the
whole install ever removed the lock). The sweep deletes only
`00LOCK-*` DIRECTORIES below `~/magpie/renv/library` (`find` default
`-P` - symlinks are never followed - `-type d -name '00LOCK-*'`; lock
depth varies by platform). The deletion runs inside that same `find`
(`-exec rm -rf {} +`): `find` hands every path to `rm` as one argument,
so no shell re-reads a path and no characters - a newline in `$HOME`
included - can send `rm` outside the library; the `-print` list only
builds the log line. Nowhere else: not the renv cache, not
`~/magpie/renv/staging`. No library tree (fresh clone) or no locks:
silent no-op; what was removed is named in the log only, never on
screen. No liveness/concurrency check: one setup runs at a time on a
course machine. It runs unsandboxed in the PARENT (full filesystem
access - the sandboxed child has no business sweeping), so
`magpie-profile.json` is unchanged and the profile schema is NOT
bumped. It sits inside the gate, not at the top of the step, so the
one call site covers all three entries - normal, licence-free and the
crash-frame re-entry below - and that re-entry is the point: a stop
mid-install is exactly what leaves a fresh lock behind. It can never
fail the gate: always returns 0.
**Damaged downloads (helper `magpie_sweep_damaged_downloads`).**
`renv` downloads a package wave with `curl --parallel`, and that path
counts a transfer as good once the file exists and is non-empty - the
"can this archive be read" check exists only in its sequential path, so
nothing downstream ever looks inside the file. A connection cut
mid-transfer therefore leaves a TRUNCATED archive in the renv cache, and
the cache is reused forever: every later install from that entry dies on
`truncated gzip input`, on a machine that did nothing wrong but have a
weak link (observed, Beaver430: `callr` and `bslib` after 50 minutes of
downloads; the compiles themselves were fine - the SDK pin of 6.9 had
already fixed those). Waiting for the failure is not a repair: the next
run, and the gate hydrate inside it, hit the same entry. So the sweep
verifies every cached archive with the same `tar tzf` that renv itself
extracts with, and deletes the damaged ones - the next attempt then
simply downloads them again. Two roots only: `$RENV_PATHS_CACHE` plus the
macOS R user cache (`~/Library/Caches/org.R-project.R/R/renv`, where
renv's own binary cache lives), `*.tgz` / `*.tar.gz` only, paths straight
from `find -print0` into `read -r -d ''` so no file name can split a
deletion. Capped at 50 files: an incident damages a handful of entries,
and emptying a cache would force a full re-download over the very link
that caused the damage - the same reason the parallel downloads stay as
they are (sequential would take hours on that link). The check is only
trusted after `tar` has read a control archive it wrote itself: a missing
or broken `tar` must never empty a cache, it only skips (logged). What
was cleared is named in the log, plus one screen line
("damaged package downloads were cleared - they get downloaded again") -
the wait needs a reason, students otherwise read it as a hang. Like the
lock sweep it runs unsandboxed in the PARENT, so `magpie-profile.json` is
unchanged and the profile schema is NOT bumped. Two call sites, both
inside the paths that download: the readiness gate (after its announce -
the scan grows with the cache, so it must never run before "just wait",
unlike the lock sweep before it; and before its probe, so a machine
poisoned by an earlier run recovers without reaching the hour)
and the run step's damaged-download retry below (damage the run causes
itself, which no pre-run sweep can prevent). It can never fail the gate:
always returns 0.
**The two prompts.** With renv active (every course machine) `start.R`'s
top block can ask exactly two questions, in this order, and nothing else
in the whole run reads stdin (the bootstrap hydrate is `prompt = FALSE`
throughout, the `default.R` chain has no prompt, and `runscripts` +
`submit` are on the command line so the script/submission menus stay
closed): `Update now? (Y/n)` when the live feed is ahead of the
installed set, and `Try to fix automatically? (Y/n)` when
`DESCRIPTION` version bounds are unmet. The update prompt is
**near-certain on a first run**: magpie's own `.Rprofile` bootstraps the
library with `renv::hydrate`, which installs graph-resolved versions,
not feed-latest (observed: `gms` 0.31.2 installed while the feed had
0.35.1 for three weeks, and magpie's own release lock pins 0.35.0 -
three different sets in play), so the feed is ahead the moment the
bootstrap finishes. **Both prompts answer YES to an empty line** and
both **crash at EOF** (`gms::getLine` returns `character(0)`, which
breaks the caller's `&&`/`if` with `logical(0)`) - so the answers are
always piped, never `</dev/null`.
**Answer `y` to both** - two piped `y` lines, and no branch on any
condition. Both prompts want yes: skipping the requirements fix is how
runs die mid-way on unmet bounds (the 2026-11 "no package called
'lucode2'" halts), and a yes to `Update now?` may stop the session -
`piamenv::stopIfLoaded` fires because `ask()` has itself loaded `gms`,
so updating `gms` updates a loaded namespace - but that stop happens
*after* `updateRenv()` has written to disk, which is what makes the
retry below converge. Because both prompts want the same answer, the
pipe is **prompt-count-independent**: whether zero, one or two fire,
every live prompt gets `y` and the run converges in at most one
restart. A `renv.lock` at the repo root **never exists in course
clones by design** (`start.R` snapshots into `renv/archive` only, and
magpie gitignores a root lock - its own `.Rprofile` disables the sync
check for exactly this reason), so any branch keyed on one is a
guaranteed false path; the shipped `renv/archive/*_renv.lock` files are
inert release artifacts that nothing at runtime reads. `autoRenvUpdates`
must never be set: it would run the update unasked. The `git config
--global credential.helper cache` "Permission denied" line the bootstrap
emits inside the sandbox is expected and benign (the profile does not
cover `~/.gitconfig`; `gert` carries on).
**ONE retry, on two signatures.** start.R swallows run errors, so SUCCESS
IS DECIDED BY ARTIFACTS: a NEW `~/magpie/output/default_<timestamp>`
folder (pattern pinned from magpie master: `cfg$results_folder <-
"output/:title::date:"` with `:date:` = `_%Y-%m-%d_%H.%M.%S`, title =
`default`), different from the newest complete folder that existed
before the run, containing `fulldata.gdx` + `full.lst` (the run-folder
`submit.R` - copied from `scripts/run_submit/submit.R` - stops without
`fulldata.gdx`; `full.lst` is the GAMS listing) plus `report.rds` +
`report.mif` (written by `scripts/output/rds_report.R`, the last
script of the default postprocessing `cfg$output <- c("output_check",
"extra/disaggregation", "rds_report")`, which the run-folder
`submit.R` runs automatically via `sys.source("output.R")` - no extra
`output.R` call needed). A non-zero child exit normally fails
regardless of artifacts - with THREE exceptions: if the child log
contains `Please restart R`, the update-to-latest stopped a loaded
namespace as described above, and the step runs ONE fresh R session
(screen line "package update restarted R, model run starts now", the
prompts there are silent - versions now current); if the child log
shows the I11 crash frame - BOTH `loadNamespace` AND `getLine` present
(the message TEXT is localized, the observed German variant proves
grepping messages unsafe - only the frame names are) - then the run
itself broke the library the gate had just proven, so the gate runs
once more before the retry (probe; one repair when it fails; repair
fails = the gate verdict, no retry); if THIS attempt's run renv log
names a damaged download - `truncated gzip input` or `error
decompressing archive` (I17, helper `magpie_run_renv_damaged`) - the
cache entry is cleared first and the retry simply downloads it again.
That third signature is the only one read from the run folder's
`log_renv.txt` rather than the child log: renv prints its summary line
to the console and keeps the tar-level error in that file, so the child
log cannot carry it (observed, Beaver430). It also requires the newest
run folder to be one THIS attempt created - otherwise one old run's log
would reopen the branch on every later failure. STILL ONE retry in
total: the signatures are tested on the first attempt only, and after
the retry a non-zero exit or a missing new complete folder fails the
step. The signatures are keyed narrowly on purpose: a build error (a
compile, a missing header) has no signature and is a real failure, and
retrying a swallowed model error would burn an hour to reproduce it.
Any failure:
`magpie_fail "full magpie run (check the run folder under ~/magpie)"`,
exit 1. Verified success writes the marker, prints the OK line and
feeds "setup: full run finished".
Partial/failed run folders stay where they are (decision: never clean).
**The killed child (I14).** The attempt's exit code is always logged
(`full run: child exit rc=<rc>`) - before I14 it was dropped, which made
the OOM reading an inference. A non-zero rc of 137 (SIGKILL), or a child
log whose tail says `Killed`, means the machine ran the child out of
memory: the step writes `~/setup-magpie/.setup-fullrun-killed` (rc +
timestamp) and the verdict becomes `full magpie run was killed (out of
memory) - close other programs and rerun this file` through
`magpie_fail`, so triage reads the class off the feed immediately. A
kill earns NONE of the three retries above: an OOM never heals in
seconds and a retry costs another hour. The fix stays operational - the
script neither tunes memory nor trims packages (the machine is simply
too small); it names the kill and stops the student from rerunning
blind into the same wall.

## 7. Error handling (from `magpie-opencode.sh`)

- Network: `curl -sS -fL --retry 4 --retry-delay 5 --retry-all-errors
  --connect-timeout 15 --max-time 900`, `-C -` resume, intact-temp skip,
  checksum mismatch = delete + retry.
- Step retry 3x (10 s / 30 s waits), then pass 2 in a fresh process
  (`MAGPIE_PASS=2 MAGPIE_PASS1_STEP=<step> exec bash <self>`; lock
  self-re-adoption, warm sudo
  timestamp survives). Pass 2 failure = the failure verdict, exit 1.
  Never a third pass.
- `magpie_fail` additionally feeds `setup: FAIL <step>` + the detail
  block (capped at 3200 B) before exiting, so the teacher reads a log
  tail, not just the step name. The detail = `System: <sys> | <arch> |
  code name: <handle>` + `--- gate machine facts ---` (only when the
  readiness gate read a failure, 6.10, I22: the fixed-label machine facts,
  placed ahead of everything the cap may drop) + one of `sdk pin: adopted <path>`,
  `sdk pin: no installed SDK links - continuing unpinned`,
  `sdk pin: default toolchain links` (only when the 6.9 probe ran on
  this machine - without it a mac failure cannot be read as "the pin
  worked", "the pin never fired" or "nothing links at all"; the three
  outcomes never share a line) + (`FAILED STEP (twice,
  reproducible): <step>` for step failures, the results list for check
  failures) + `--- last 12 run renv log lines ---` (the newest run
  folder's `log_renv.txt`, when it exists - it holds the one error the
  console never shows, a damaged download, I17) + `--- R library repair
  lines ---` (only when the readiness gate decided this failure: the few
  lines of its child log that name the cause, 6.10, I18) + last 25 log
  lines.
  That ORDER is the point: the cap exists because the machines that
  fail are the ones whose post may not fit through their own link, so
  the bytes are spent on the detail the reader cannot get elsewhere -
  a cut post loses the setup tail from its newest line onward (the one
  newest line itself survives inside `FAILED STEP`), never the renv
  section ahead of it. On screen, instead: `SETUP FAILED (twice, reproducible):
  <step>`, the check results (check failures only), the R library repair
  lines (only when the gate failed, I18), `  your code name:
  <handle> - tell the TA this`, `  everything else:
  ~/setup-magpie/setup-log.txt`. No AI prompt, no `##` frame, no
  `setup-help.txt` - the code name plus the log file are what
  the student hands the TA. Fix hints stay inside the step text itself
  (that is where the Ubuntu/WSL hint already lives). On the macOS
  hard-fail paths that found an R below the course pin (6.5, 6.10) the
  removal howto is said BEFORE the verdict line: the rerun hint,
  `sudo rm -rf /Library/Frameworks/R.framework`, the resolved Rscript
  path and what the deletion loses (that R's packages; the course
  folders stay). Without a feed
  (`STATUS_URL` empty or no curl - nothing can be uploaded) the last 25
  log lines go to the screen instead of the feed pointer line.
  The `(twice, reproducible)` part is honest only when the SAME step
  failed in both passes, so it needs `MAGPIE_PASS=2` AND
  `<step> = $MAGPIE_PASS1_STEP` (the name `magpie_step_failed` exports
  before the re-exec). Any other pass-2 failure says
  `(pass 2, after: <pass-1 step>)` - the TA still sees a retry happened -
  and a pass-2 failure with no recorded pass-1 step just says
  `(pass 2)`. A direct first-pass fail prints
  `FAILED STEP: <step>` / `SETUP FAILED: <step>` - calling a single run
  "reproducible" was a lie for every direct `magpie_fail` (the full-run
  path had run once).
- sudo: blind retry loop, cap 6, keep-alive only after a real prompt:
  `sudo -n true` every 60 s, cap 720 ticks (12 h), self-exit once the
  owner process is gone - the loop watches `$$`, captured BEFORE the
  fork (bash keeps `$PPID` at the OUTER parent inside a subshell).
  `magpie_stop_keepalive` kills the loop, removes the pidfile and runs
  `sudo -k` - killing the refresher alone is not enough, sudo
  remembers the password for minutes.

## 8. Checks (`magpie_run_checks`, bash 3.2 rewrite of the old block)

Results accumulate in a newline-separated string (no arrays):
`gams` (found via PATH or the per-OS locations, run in a `mktemp -d`
scratch dir, removed afterwards - never in the folder the script
stands in, because GAMS writes there; no scratch dir = FAIL; with
`MAGPIE_COURSE_LICENSEE` set, a banner naming that licensee PASSes as
`gams (course licence found)` - embedded or NOT: a machine whose course
licence is already installed survives a rerun of the unfilled script;
without an embedded gamslice the banner must additionally carry no
`demo|expired` wording (a demo can never pose as the course licence;
with an embedded one the name outranks it); else a banner matching
`demo|expired` FAILs (demo licence) - UNLESS licence-free mode is
declared (`MAGPIE_NO_COURSE_LICENCE`, 2): then it records
`SKIP gams (course licence absent - the solve and the full run are NOT
tested)` and sets `MAGPIE_SOLVE_UNTESTED`, the fact the full-run step
(6.10) and the verdict (10) read; the mode changes nothing else -
gams missing, licence file missing and the no-temp-folder FAIL all stand;
else the weak match
`license is valid|licensee` (GAMS 54 + legacy wordings) PASSes - with
`MAGPIE_COURSE_LICENSEE` set as
`gams (licence not the course licence - tell the TA)`: a valid foreign
licence WORKS, only its owner is foreign, so it no longer hard-FAILs
(the TA confirms the solvers fit magpie); with the licensee constant
empty it stays the weak `gams (license found)` fallback; else FAIL - licence file missing),
`git >= 2.23` (integer compare), `Rscript >= 4.3` (probed with
`Rscript --vanilla`: the pure version test must not depend on the
project `.Rprofile`/renv - the gate child runs checks from `~/magpie`
where a not-yet-bootstrapped renv would otherwise fail the probe),
`pandoc`, `tex`, the R library check (lucode2+gms via a
`cd ~/magpie` subshell, helper `magpie_renv_lib_ok` - the load test is
what `start.R` needs): it runs from the full-run marker onwards as
`R libraries (lucode2, gms load)`, and a failure says "in ~/magpie run:
Rscript start.R once". A root `renv.lock` never exists in course clones
by design (`start.R` snapshots into `renv/archive/` only, 6.10), so
nothing branches on one. Nothing is printed before the marker exists:
there is no library to test yet, and a SKIP line announcing that is
noise on every first run. Parent only (`MAGPIE_CHECK_ONLY` unset): a
Landlock denial on this probe would block the gate with a message the
student cannot act on, and the sandboxed full run that follows tests
the library far better. The `full run` line: `MAGPIE_SOLVE_UNTESTED` set
-> `SKIP full run (prevented by the absent course licence, not by the
flag)` (before the escape-hatch SKIP, so the CI combination of the mode
plus `MAGPIE_FULL_RUN=0` still says what really skipped the run);
`MAGPIE_FULL_RUN=0` -> SKIP (skipped via MAGPIE_FULL_RUN=0); marker present -> run folder +
artifacts verified: PASS, else FAIL "full run artifacts missing - rerun
this file" (delete the marker and rerun to have the step redo the run);
NO marker -> nothing at all: the step at the end of this setup runs it
and the verdict block reports the outcome, so "not yet" is not a check
result. The full run line is cheap and read-only (marker
+ file tests); inside the gate child the work dir is invisible (6.7: the
profile deliberately stays outside it), so the marker reads absent there
and the line stays silent - it can never fail the gate. The block
prints to screen under one `system: <OS> <arch> | code name: <handle>`
line (no copy-block frame - the paste-into-an-AI flow is gone), goes to
the feed as "check result" (or "sandbox
check result" in the child), and any FAIL line ends the run (failure
verdict + exit 1; in the child: exit non-zero for the gate). PASS lines
are plain results, no side notes: the old
`- ask TA to confirm CONOPT once` suffix is gone, because this block is
also the feed post and a green run must never read as an open action.

## 9. Upload protocol (feed folder `https://cloud.pik-potsdam.de/public.php/webdav`)

`STATUS_URL` is the WebDAV URL of a PIK Nextcloud folder shared
"upload only". Committed empty: without the share credentials the
endpoint answers nothing, so the public build ships with the feed off
and all diagnostics stay in the local log. The teacher's fill-in is
the full share URL, with the credentials directly after `https://`,
where curl reads them from the URL - `SHARE-TOKEN` and
`SHARE-PASSWORD` placeholders in the section's example:

`https://SHARE-TOKEN:SHARE-PASSWORD@cloud.pik-potsdam.de/public.php/webdav`

The filled-in file is NEVER committed (public repository); the anchored
test on that line catches it, pinning the EMPTY line - any fill-in,
credential-bearing or not, no longer matches. Upload-only means holders
of the credential can write but cannot read or list: write-only by
construction. `STATUS_URL=""` disables uploading entirely (the shipped
default); a refused or unreachable upload is silent (`curl -s`,
`|| true`), so the course endpoint can die mid-run without costing a
student their setup.

Every post: `<handle> | <OS> <arch> | v<hash> | <text> | file=<name>`
(text may be multi-line, so the `file=` field sits at the post's end;
it is TRAILING - fields 1-4 keep their exact positions because external
parsers key on them) is written to a `mktemp` file and sent with `curl -m 5 -T
<file>` - a PUT with a real `Content-Length`, one file per post named
`<handle>-<YYYYMMDD>-<HHMMSS>-<pid>-<n>.log`. The counter matters: PUT
overwrites on the target, so two posts in one second must not share a
name. Never fails the caller. A failed upload is retried exactly once
against the SAME object name (the target is resolved once, so the retry
PUT-overwrites its own object instead of posting twice; the counter
still moves once per report) and a second failure is silent as well. The body is sanitized at this choke
point and only then capped at 3200 B - the cap sits BEHIND the
sanitizer, because a PII replacement can lengthen the body - and the
header and the trailing `file=` field ride on top of it, so one post
stays inside the 3300 B upload budget the harness guards. `v<hash>` = first 12 sha256 hex of this
file with the two teacher fill-ins MASKED (`magpie_setup_version`):
the `STATUS_URL=` line becomes a constant and the `COURSE_GAMSLICE`
heredoc body is dropped, markers kept - so every filled copy of one
build shares one hash, which the teacher records per build via
`bash setup-magpie.sh --script-hash` (early-exit flag: prints the hash,
no log/handle/lock/feed/relocation), and an agent maps hash -> build
across all distributed copies. Computed at entry (awk + uname-based
shasum/sha256sum, "unknown" if the tools are missing). Unknown hash =
truncated or edited download: anything outside the fill-ins changes the
hash, and a licence truncated inside the heredoc loses its closing
marker - the mask then swallows the file tail, so truncation there is
detected too. `file=<name>` names the artifact the run came from - the
information a hash cannot give when no commit matches: `<name>` = the
basename of the script as ORIGINALLY invoked, captured at entry into
the exported `MAGPIE_REPORT_FILE` before any 9P relocation (a
relocation names its copy `setup-magpie.sh`, so after one no child's
`$0` holds the invoked name anymore). The pass-2 re-exec inherits the export; the gate
child and the sandboxed run/probe get it spelled into their explicit
env list like `SDKROOT` (6.7, 6.10 - children get an explicit env list,
so the parent's export alone would not reach them). Report use is
normalized: re-basenamed at use (a value that arrives through the
environment may be a full path), `|` and control characters stripped,
40-byte cap under
`LC_ALL=C` `cut` (plain `cut -c` counts characters in a UTF-8 locale -
measured with GNU - so a 40-character multibyte name could ride in with
over 100 bytes; forcing C makes the cap bytes everywhere) - so the
field can never split or replace a post line; an unset variable falls
back to the basename of `$0`, an empty result says `unknown`. Being a
basename it holds no directory part (a `/mnt/c/Users/<name>` path never
reaches the feed), and it rides the same sanitizer as every other
byte - a username inside the download name gets the same token-boundary
replacement as everywhere else: only standalone tokens become the code
name, a token glued to a `-` or `.` stays (a `lena-magpie.sh` download
keeps `lena` - the harness proves both sides).
Every body passes `magpie_sanitize`
(one PII choke point inside `magpie_report`): $HOME -> `~`, hostname
-> `HOST`, the hostname minus its `.local` suffix -> `HOST`, the
account's real name (`magpie_realname`, when at least 3 characters) ->
the code name, username -> the code name (`${MAGPIE_HANDLE:-unknown}`).
Replacement is literal and token-boundary only: a token counts between
non-token characters, so a short name never hits inside an unrelated
word. Order: home, host, host base, real name, user. Secrets
never reach the log by design: sudo reads the password from the tty
only, the licence text is written to its file only, HU_API_KEY is the
literal placeholder here. The upload URL (with its credentials) never
reaches the log either: `curl -s -o /dev/null`. Sanitizing third-party
output is best-effort; handles stay pseudonymous.

Milestones: "setup: start"; installs (opencode, nono, gams <ver>,
profile pulled); "setup: full run start" /
"setup: full run finished" / "setup: full run skipped
(MAGPIE_FULL_RUN=0)"; warnings (licence placeholder, low disk);
"setup: retry pass 2 after: <step>" when the fresh-process retry
starts; the check block; "sandbox check result"; "setup: run
finished". `setup: FAIL <step>` before every abort carries the detail
block (system string, SDK pin decision, check results or failed step,
the newest run's renv log tail, the R library repair lines when the gate
failed, last 25 log lines - see 7 for what each
is for and why they sit in that order) in the same post, capped at 3200
bytes for the whole block (kept from the old transport: no server limit
forces it now, and small posts stay readable in the folder). `magpie_feed_on` (URL set +
curl present) is what `magpie_fail` checks to decide whether that post
happened: with no feed available the last 25 log lines go to the screen
instead, so an offline student still has something to read.
The EXIT trap reports unexpected
deaths as "setup: CRASH exit=<code>" + last 10 log lines (same cap):
any code but 0/130, or 1 without a prior FAIL post; never in the
check-only child (the gate reports there). That child skips the lock
cleanup too: `--check-only` never takes the lock and that sandbox cannot
see the work dir, so reading `.setup.lock/pid` there is a denial with
nothing to decide (reported exactly that way on a real macOS machine).
Teacher reads the folder in
the Nextcloud web UI (no live page: files arrive as runs progress, and
`watch` on the folder listing works too), uses code names to track
FAIL/silent students. Students that never appear in the folder never
started the script (PowerShell instead of WSL, failed download) -
absence is a signal too. Retirement: untick the share link (further
uploads are refused, the scripts ignore it), delete the folder to purge
the data - no server state is left anywhere.

## 10. Verdict block

The LAST output of a successful run - the old NEXT STEPS block (cd,
run folder, own-scenario command, laptop advice) is GONE: the course
page has all of it, and a run that worked should end in something a
student recognises at a glance rather than four lines of instructions.
Three `magpie_say` lines between `=` bars (=, never #: nothing else in
the output uses them, so the verdict is the only banner, and the old
`##` frame must stay absent):

```
============================================================
 SETUP COMPLETE - MAgPIE is installed, checked and working
   checks: no FAIL   sandbox: ok   default run: <marker content>
============================================================
```

`default run:` is the marker content, or `skipped (MAGPIE_FULL_RUN=0)`
when the escape hatch was used (`see above` as the last resort, it
cannot happen on the green path). On a licence-free machine
(`MAGPIE_SOLVE_UNTESTED`) the banner claims nothing about solving -
` SETUP COMPLETE - installed and checked, solve NOT tested` - and the
run line reads `default run: solve untested (course licence absent)`: a
reader must not take a machine that never solved for a working course
install. Those legacy `setup-help.txt` /
`setup-help-profile.json` dumps are gone long before the verdict: the
entry sweep (2) deletes them, green or failing alike - nothing writes
them any more, and a stale FAIL block next to a machine that just
passed everything is pure confusion. The same verdict is then the log's
last line: `magpie_log "SETUP COMPLETE - all checks passed, full run
<rel>"` (licence-free: `... solve NOT tested (course licence absent)`),
so `tail -n 1 ~/setup-magpie/setup-log.txt` answers "did it
work?"
without reading the whole file. Both the fresh-run path and the
marker-verified short-circuit print it - a rerun of a finished install
must not end in silence. `magpie-opencode.sh` prints one
`OK: setup complete - starting opencode in ~/magpie` line before the
launch, on both its fast path and its install path.

## 11. Verification status

Harness (tests/test-setup-magpie.sh, Linux x86_64 + AVX2 host else
exit 77 - the pinned GAMS/opencode linux builds are x86_64-only, fake
HOME, stub binaries only, real git only against a local origin; PATH is
a curated minimal bin dir so a host tex/pandoc/Rscript/gams can never
shadow the stubs; LC_ALL/TZ/USER are pinned per scenario and a lock
function (_magpie_env_lock) unsets EVERY variable a host export could
steer through - script-owned knobs (mode, OS, rc path, pass state,
feed header fields, licence probe cache, disk tiers, tree overrides)
and every STUB_* stub knob; a startup guard refuses to run the suite
unless every STUB_ name in the file sits in that lock; GIT_DIR-style
git pointers are cleared before the fixture repos are built; pinned
block sedded to 9.9.9/fake shas; scenario
trees cloned from one template via hardlinks; previous scratch moved
aside with a detached background rm): 1390
assertions (1389 without shellcheck) - syntax (bash -n, bash32
guard on script and harness - it flags bash4+ syntax AND the 2's hard
rules: double bracket, dollar-RANDOM, process substitution - shellcheck
-s bash where present; a per-idiom fixture self-test pins the guard
pattern ITSELF, so narrowing it goes red); pin
placeholder guard;
disk abort + warn tiers (incl. the raised 9 GB / 18 GB boundaries; the
`df` probe target pinned on the SOURCE text - the stub answers
path-blind, so only the pin catches a probe regressing to a folder the
entry no longer creates);
a low-disk E2E on a WRITABLE HOME aborts before the clone and proves
the entry creates only the work dir - `~/magpie` comes with the clone
step alone;
root guard; entry guard (an
unwritable HOME: the failure verdict is the only output on screen, and
neither the work dir nor `~/magpie` is created); legacy sweep (old log
MOVED in, APPENDED when a work-dir log exists, markers moved with the
work-dir copy winning, handle moved unless a new one exists -
`magpie_greet` keeps a migrated code name and a fresh run without one
lands the new name in the work dir, `~/.magpie-course` removed, every
junk name dropped, and a FULL old-layout machine - state in `~/magpie`,
handle at the old path, junk everywhere - migrates through a green E2E
run that keeps the code name and verifies the MOVED full-run marker
against the run artifacts still sitting in the clone (the marker path
is clone-relative - nothing under `output/` moves) instead of
rerunning); lock live/stale (a second window
exits quietly and leaves the FIRST run's keep-alive + `setup-dl-*`
untouched; the stale reclaim is asserted from OUTSIDE the exit code -
an early `exit 0` inside the lock function (dead pid believed alive)
must not skip the proof: silent screen and the reclaimed lock released
on the owner's exit); system string before the OS is set; retry helper +
fresh-process pass 2; sudo loop
+ keep-alive (killed BEFORE the gate - asserted with a live keep-alive
in a dedicated sudo-prompt E2E, and `setup-dl-*.pkg` checksum mismatch
asserting no sudo ran before verification; a second start while the
pidfile pid is alive never stacks a second loop - same pid kept, owner
exit stops the one loop); handle create-once/reuse
(no box, and `magpie_greet` lands in the log, not on screen; a present
but EMPTY or UNREADABLE handle file heals to a fresh name, never an
empty one and never a leaked `cat:` error);
download policy pinned on the
source text (`curl -sS -fL --retry 4 --retry-delay 5
--retry-all-errors`, `--connect-timeout 15 --max-time 900`,
`magpie_curl -C - -o` - a quiet flag drop would keep the behavioural
download tests green while course downloads lose retries and the stall
guard); feed target guard (anchored EMPTY `STATUS_URL` - any
fill-in, credential-bearing or not, breaks the anchor); PUT
uploads recorded with credentials stripped - the stub strips (a password
holding "@" too), a fake filled-in link proves no token/password reaches
any artifact (the harness templates run ON one, so every E2E feed
assertion doubles as the leak guard; start
with masked-hash header, check block, FAIL, run finished); upload names
unique (handle-date-time-pid-counter, two posts in one second);
version-hash fill-in invariance (`--script-hash`: one hash for the
plain, licence-pasted, blank-heredoc and nofeed copies plus the repo
file, differs from the raw file hash, an edit outside the fill-ins
changes the hash, the flag itself touches no state); feed
v2: sanitizer (home/host/host-base/real-name/user, token
boundaries, `unknown` fallback without a handle),
trailing `file=` field (invoked artifact name: `|` and control
characters neutralized, 40-byte cap, `$0` fallback when unset,
inherited through the pass-2 re-exec, spelled into the gate and
sandboxed-run env lists, proven on the day-one E2E feed),
`-s -o /dev/null` proven (stub response/progress noise never reaches
the log), failing upload never fails the caller, mktemp failure
silent, failing uploads ignored, `STATUS_URL=""`
uploads nothing, combined FAIL
detail with 3200 B cap (deep tail cut; the screen gets only the verdict
+ log path, and with `STATUS_URL=""` the log tail goes to the screen
instead of the feed pointer - pinned both ways: with a live feed the
tail must stay off the screen; the `(twice, reproducible)` claim only
at `MAGPIE_PASS=2` AND for the step `magpie_step_failed` re-ran - a
first-pass direct fail feeds `FAILED STEP:
<step>` and screens `SETUP FAILED: <step>`, the same fail at pass 2
keeps the claim both ways, a DIFFERENT step at pass 2 says
`(pass 2, after: <pass-1 step>)` without the claim, a pass-2 fail with NO
recorded pass-1 step says plain `(pass 2)` - no after-clause, no claim -
and the pass-1 step name must reach the re-executed process),
CRASH on unexpected exit (3, silent 1; none after a FAIL post, none
in the check-only child), retry-pass-2 announce; config
write incl. foreign `.bak` and the vLLM keep guard (marker kept
byte-identical, no `.bak`, repair included, course config carries
no marker); HU key dedupe; cache dirs created + rc
lines deduped; rc appends survive a missing final newline; licence placeholder/
blank-heredoc/pasted/mode-600/demo-gamslice-replacement
(with `.bak` + feed line, proven against the REAL demo banner wording
that names a licensee and calls itself valid)/darwin-700; expired
foreign AND expired course licences replaced; unreadable banner + an
identical file -> "already in place", no `.bak`, no feed line; a written
licence the banner still reports as demo/expired FAILs the verify; the
sudo path leaves no licence tmp file; checks table (licensee-name PASS, demo FAIL,
foreign-licence PASS with the tell-the-TA note, weak-check fallback, unlicensed FAIL, a
licensee-naming demo FAILs WITHOUT embedding (only the embedded name
outranks demo wording), probe temp dir
cleaned, no-scratch-dir FAIL, R/pandoc/tex/git lines, R library check
(no line before the marker, PASS/FAIL with the marker, probe never runs
in the gate child),
full run no line before the marker/PASS/FAIL (each single missing artifact
FAILs)/SKIP-via-env);
licence-free mode (`--no-course-licence` in any argument order turns the
demo banner into the exact SKIP line, without the flag the FAIL wording
stands byte-identical; gams missing, licence-file missing and the
no-temp-folder FAIL all still FAIL with the flag; the course-licence
banner PASSes identically with the flag - a real licence leaves nothing
for it to say; `--check-only` + flag reaches the child in both orders,
the exported mode alone reaches it too; the gate child's `env` list
carries the mode (as ONE env word even under a newline-only host IFS -
mac-bench r1), a student's list stays unchanged; the run-PATH helper
composes the resolved gams folder, the tex bin and the login PATH in
exactly that order; licence-free E2E day
one exits 0 with both SKIP lines, no start.R call, no hour announce, no
marker, the readiness gate announced (exactly once, its sandboxed probe
child receiving the composed run PATH - resolved gams folder, tex bin,
login PATH, in that order) and probed in place of the solve,
and the feed/verdict/log all saying solve NOT tested - the log's LAST
line asserted; a gate that cannot repair FAILs the licence-free run with
the standard step name, and its pass-2 re-exec proves the export because
the re-exec drops CLI arguments; the step branch alone keeps the gate
and writes no marker; the exact CI shape - `MAGPIE_FULL_RUN=0` plus the
mode - still reaches the gate, SKIPs with the licence reason and not the
escape-hatch one, and writes no marker, and an odd mode value reaches
the gate child's `env` spelled as =1; one transient probe failure is
healed in place by exactly ONE repair and still announced exactly once;
with a machine that really solved once (marker AND all four run
artifacts present) the mode under-claims - no marker PASS
line, the gate still runs and announces once, the marker file holds its
one original line untouched, the verdict AND the log's last line stay
caveated);
verdict block (`SETUP COMPLETE` banner on screen + the same verdict as
the log's last line, on BOTH the fresh-run and the marker-verified
rerun path, `skipped (MAGPIE_FULL_RUN=0)` variant; no `##` and no
failure line anywhere on a green run; no `setup-help.txt` ever
written - the stale dumps older copies left behind are deleted by the
entry sweep, green path or not);
check-only child isolation (the child creates not even the work dir;
with a full-run marker present but the whole work dir unreadable - the
real sandbox view - the child stays green and prints no full-run line);
pack pull pin + drift + wrong-version-after-
pull (a registry handing back a stale pack despite the pinned ref fails
the step, never a silent pass) + profile build/
validate/keep-modified/stale-generated-regenerates-with-`.bak` (+ cache
write-list on both OSes, the R user dirs asserted as read entries
INSIDE the `read` block - the same path in `write` must never satisfy
them - and as write entries; PATH-gams extra read entry, the framework
grant derived from `MAGPIE_GAMS_FRAMEWORK_DIR` (an override must not keep
the default `/Library` root), a symlinked PATH-gams granted and
run-pathed at its REAL folder on macOS too (relative and absolute link),
a GAMS sysdir under `$HOME` granted while `$HOME` itself never is, the
licence dir listed once even when it IS the sysdir, the step leaving
IFS byte-identical to the default - the nested read-dir helper keeps
its own save, never the builder's (mac-bench r1));
9P relocation (Windows-drive copies relocate `MAGPIE_SELF` to the
native copy and the original stays untouched, the copy lands 600 under
a 022 umask with its folder 700, native reruns do not recopy, a missing
`stat` is tolerated, a blocked copy stays non-fatal
and is logged); apt calls
carry the dpkg lock timeout (base + tools, update + install); ubuntu floor
blocks < 24.04 with the wsl hint; dev-lib guard (missing or half-configured
package reruns the install, too-old apt R blocks the step); TinyTeX
step (half TinyTeX dir heals via rm -rf + reinstall on BOTH roots incl.
macOS `Library/TinyTeX`, complete dir skips + registers, no false
heads-up; body refreshes tinytex FIRST - `install.packages` call before
the gate call, its chatter reaches the log (never silenced), a pre-0.46
gate version fails the body, drives the retries to the cap and the
pass-2 verdict, and installs no tex folder - the gate floor is pinned
on the SOURCE text (`packageVersion < 0.46`: the Rscript stub mirrors
the contract, it cannot execute the snippet, so a silently lowered
gate must go red here); reactive old-R verdict (I20, stub
`STUB_R_VERSION` knob, default = the pin): a below-pin R with a TeX
failure swaps the macOS pass-2 verdict to `your R <found> is older
than the course R <pin>` - pass-1 hands over under the new step name
(so the pass-2 claim stays honest), the pass-2 screen carries the
removal howto lines incl. the resolved Rscript path, and the same
failure on Linux or at/above the pin keeps today's `TinyTeX install`
verdict with no advice anywhere; the same machine state on a gate
hard-fail APPENDS the advice under the intact leading verdict line
(the `(twice, reproducible)` claim proves the appended name survives
the pass model), keeps the repair lines on screen and in the post,
and keeps the post inside the upload budget - and the floor's
derivation from `R_VERSION` is pinned on the SOURCE text; macOS pkg steps incl. checksum
mismatch
blocking sudo, gfortran off-PATH register (skip + install branches,
rc + run PATH), the FC-probe loop regression (stubbed R: FC resolves =
skip + the FC bin dir registered, FC unresolved = retry + fail with
ONE diagnostic line listing BOTH bin dirs; the snippet's mechanisms -
first-token scan, `file.access` executability gate, bare-name
`Sys.which` - pinned on the SOURCE text for the same reason);
GAMS linux self-extractor; clone guards (foreign dir and
foreign origin now MOVE ASIDE instead of failing - each an E2E: the run
reaches its happy end, the old content survives untouched under
`~/magpie-<date>`, a fresh clone owns `~/magpie`, the move is on SCREEN,
the offending entry name / origin URL is in the LOG and the aside
milestone in the feed; plus two units for what the loop cannot see or
could clobber - a plain FILE at `~/magpie`, and a `~/magpie-<date>` name
already taken by an earlier move (the second one takes a `-HHMMSS`
suffix, nothing nests into the first); ssh/`.git`/trailing-slash/fork origin accepted, removed
origin proceeds, interrupted heal, and every legacy `~/magpie` name
tolerated by the guard as a UNIT (`magpie_clone_magpie` run with all
of them present at once - own log, help dumps, markers, `setup-dl-*`,
dl tarballs, extract dirs, pid + lock - since the real entry flow
already swept them; this also pins the clone step as the only maker of
`~/magpie`), and both paths that must stay calm asserted to move NOTHING
(no dated folder, no screen line): the allowlist-only folder and the
interrupted heal.
one E2E proving the entry sweep moves the markers out of
`~/magpie` (clone then sees a bare folder, the run FAILs only on the
migrated stale marker),
and the two scripts' guard lists compared VERBATIM (comments aside -
both specs pin one shared list, only the reaction after it differs:
relocate here, refuse there));
gate (child output and nono's own banner in the
log exactly once and NOT on screen, parent prints the sandbox OK line,
child exit code wins, sudo cooled at that instant), full run
step (sandbox command shape, caches + PATH passed, marker +
artifacts written, keep-alive dead + sudo cooled, verified marker skips, non-zero
exit -> failure verdict (also with complete artifacts), a `Please
restart R` signature exit earns exactly one fresh-R retry (second
session lands the marker; two such exits = capped, verdict), swallowed run error
caught by missing artifacts, old folder not accepted as new, newest of
two complete folders wins into the marker, escape hatch, caffeinate
wrap on darwin and NO wrapper on linux (also with a newline-only host
IFS - gate must never lean on word splitting, mac-bench r1); readiness
gate before the run (hydrate announce precedes the probe, probe
precedes the run sandbox call and the hour announce, all order-pinned:
probe first in nono.log + rscript.log, announce first on screen),
failed probe + successful rmarkdown-first
repair (both hydrate calls, rmarkdown first, pinned on the repair
command) re-probes and proceeds, failed repair = the standard pass-2
retry (re-exec, pass-1 step recorded, `retry pass 2 after: <gate>` fed)
and in pass 2 the gate verdict fed + screened, both with NO
`full run start` upload and no second repair or
re-probe, the I11 crash frame (`loadNamespace` AND `getLine` in the
child log, localized message text) earns gate + repair + the same ONE
retry (repair heals, second session lands the marker; a second crash
= the run verdict, never a second repair, never a probe without a
retry left));
gate failure detail (I18): the probe's error AND the repair's own chatter
both land in `.setup-gate-child.log` (and still in the setup log, never on
screen - a repair that succeeds posts nothing), the repair chatter is
pinned off the SOURCE text as no longer silenced, one gate call per child
log (a second gate call replaces the first repair's lines and keeps only
its own two probes); a repair whose renv chatter names a dead repository
FAILs with the CHILD's exit code ignored (renv exits 0 there - a stub that
prints the reason and does not heal is what models it) and posts
`--- R library repair lines ---` + the `error downloading` line, screens
the same reason, and asks the address again unsandboxed: no answer there =
the connection verdict (feed + screen, the TA sentence gone, probe URL
recorded, probe failure logged, log tail still present, post inside the
3200 B budget), answer there = the TA verdict verbatim with the repair
lines still posted; build-failure chatter keeps the TA verdict and posts
the compiler line WITHOUT any repository probe; a repair that says nothing
renv-shaped keeps the old verdict, no repair section and no probe);
E2E day-one green run (8 heads-ups - seven installs + the readiness
probe announce - OK lines, rc dedupe, licence
written, clone checked out, no `.setup-finished`, `setup-dl-*` cleaned,
full run marker + artifacts,
profile write-list, cache rc lines, greet line in the log and off
screen, plain `PASS gams (course licence found)` with no to-do note;
the two piped `y` answers (lock-file-independent, every prompt wants
yes) are proven in the adjacent unit scenarios, incl. caffeinate on
darwin)
+ second run all-skip (full run PASS line, verdict banner on screen
and as the log's last line, start.R ran once)
+ E2E transient readiness-gate outage (first probe + repair fail): the
standard retry pass takes it (`retry pass 2 after: <gate>` fed), pass 2's
gate passes and the run lands with the hour announced EXACTLY once over
both passes, one start.R call, marker + verdict
+ E2E MAGPIE_FULL_RUN=0 (green, skip notes, no marker)
+ E2E deleted artifacts -> FAIL -> marker removal heals
+ E2E reproducible failure -> pass 2 -> failure
verdict + FAIL feed line (step named, code name on screen, no
`setup-help.txt`). Regression: tests/test-magpie-opencode.sh still
233/0 (pins among them: 4 guard-pattern fixture
self-tests, the cross-file guard-list identity, the verdict quoting
the log's last line, the entry guard on an unwritable HOME (4) plus
the low-disk E2E on a writable HOME (2) and its df probe pin (1), the
download policy pinned on the source text (3), the non-stacking
keep-alive restart (2), the sweep conflict semantics of the launcher's
own copy (6), and the post-pull pack version check (3); 232 without
shellcheck; incl. the cleanup-ownership tests: owner exit stops the
keep-alive and removes the lock; a non-owner exit leaves both alone;
the rc-append newline guard: an append to an rc without final
newline starts its own line; the launcher clone guard tolerating the
whole legacy `~/magpie` set as a unit - `setup-help-profile.json`,
`setup-dl-*`, `.setup-fullrun-ok`, markers, tarballs, extract dirs -
and an entry-sweep E2E moving an old-layout machine's state into the
shared work dir, the migrated finish marker driving the launcher's
fast path).

Live pending (course day / reference machines): real GAMS download +
extract, macOS pkg installs incl. Gatekeeper of `sudo installer`
targets, unattended CLT install, CONOPT in the overnight run log, HU
answer on HU network, the full day-one run incl. the real ~40 min
full run on Intel + Apple Silicon +
WSL, read/write-list completeness of `magpie-profile` (expect one denial
round, and it can only be read on macOS - see below), stdin forwarding
of `nono run` to the sandboxed
child (the full-run prompt answers rely on it).

Denial rounds are a macOS method only (measured with nono 0.82.0 on
Linux): inside a Landlock sandbox a denied read returns `EACCES` for the
program that asked, while nono's own footer says "No path denials were
observed" and `--diagnostics-json` lists none - Landlock never reports a
denial to userspace, only Seatbelt does. A missing grant on Linux is
therefore visible only as the failing command's own error, and the
completion check for this class runs on macOS: which sandboxed session
denied what is read from the adjacency in the setup log, and the
`command` field of `~/.local/state/nono/sessions/<id>.json` names the
program that ran there.

Accepted residual, not pending work: one read of
`~/setup-magpie/setup-log.txt` is still reported inside the sandboxed
hydrate and full-run children. Those children run R, not this script, and
no path here reads the log from inside a sandbox - the failure post and
the crash tail are its only two readers and neither runs there - so the
reader lives outside this repo and naming it would take a macOS session
listing. Nothing depends on the answer, so the maintainer closed it as
cosmetic on 2026-12-04: no grant, no profile change, no student dispatch.
The other path of that pair, `.setup.lock/pid`, was ours and is fixed
instead of granted (7), so the profile and `MAGPIE_PROFILE_SCHEMA` stay
untouched by this class of problem.

Real-machine verification of the I16 SDK pin (6.9): dispatched through
`mac-bench.yml`'s pre-input on an Apple-silicon runner (one-shot tool,
retained outside the repo): the poisoned-SDK copy must break default
linking (hard validity gate), the sourced script's probe must then adopt
the older working SDK and linking must work again, healthy machines stay
untouched and a machine with nothing linkable continues unpinned - 15
checks green, run 47120135563 (2026-12-03).

Real-machine confirmation on the machine that reported I16 (Beaver430,
macOS 26.6.2, build v616030f430b9, 2026-12-03): its own setup log shows
the default SDK failing to link, `MacOSX26.sdk` adopted, and then EVERY
source compile of the run renv succeeding (`S7`, `processx`, `curl`,
`ggplot2`, `sass`) - the twelve renv failures of the pre-pin build are
gone. What that run then died on was a damaged download (I17), not the
SDK. The I17 sweep is harness-covered only: pending its first real run
on that same machine, which is deliberately left in its broken state so
the sweep has something to clear.

## 12. Teacher to-do before the session

1. Fill in the TEACHER SECTION at the very top of the file:
   a. Paste `gamslice.txt` between the COURSE_GAMSLICE markers - in
      this ONE file only (the two old scripts are gone).
   b. Paste the full share URL into `STATUS_URL` - token and password
      right after `https://` (see 9). The committed line is empty, so
      this step is what switches the feed on - NEVER commit or upload
      the filled-in file.
2. Run `bash setup-magpie.sh --script-hash` on the filled file and
   record the printed hash with the build: the fill-ins are masked out
   (see 9), so every distributed copy reports this one hash.
3. Upload `setup-magpie.sh` to Moodle (licence + credentials inside =
   course-only).
4. Run the live tests in 11; extend the profile read/write-list if a
   denial appears.
5. Read the feed folder in the Nextcloud web UI during the session;
   afterwards untick the share link and delete the folder (see 9).
