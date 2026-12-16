#!/usr/bin/env bash

# ============================================================
# TEACHER SECTION - edit only here before distributing
# ============================================================

# Live status feed: a PIK Nextcloud folder, shared "upload only" and
# reached over WebDAV. Every post lands there as one small text file.
# Committed EMPTY: without the share credentials the endpoint answers
# nothing anyway, so the public build ships with the feed off and all
# diagnostics stay in the local log. To switch the feed on before
# distributing, paste the full share URL with the credentials right
# after "https://" - curl reads them from the URL, so students do
# nothing. Full example, replace the two placeholders, keep the rest
# as it is:
# https://SHARE-TOKEN:SHARE-PASSWORD@cloud.pik-potsdam.de/public.php/webdav
# NEVER COMMIT the filled-in file - this repository is public.
STATUS_URL=""

# Paste the course gamslice.txt between the two COURSE_GAMSLICE lines.
magpie_licence_text() {
  cat <<'COURSE_GAMSLICE'
__PASTE_CONTENTS_OF_gamslice.txt_HERE__
COURSE_GAMSLICE
}

# Substring that must show up in the GAMS banner for the course
# licence to be believed. Whenever this is set, the checks demand it:
# with an embedded licence it outranks demo wording, without one the
# banner needs it (plus no demo/expired wording) to PASS as course -
# so a demo or foreign licence can never look like a PASS.
MAGPIE_COURSE_LICENSEE="Potsdam-Institut"

# ============================================================
# END TEACHER SECTION
# ============================================================

# Unified MAgPIE course setup for macOS (arm64 + x86_64) and WSL Ubuntu.
# One file, run with: bash setup-magpie.sh. Safe to rerun.
# Installs: git/curl (or Xcode CLT), opencode, nono, HU config, course tools
# (apt libs | pinned pkgs), TinyTeX, GAMS + licence, nono profile, magpie
# clone. Then checks (unsandboxed + sandbox gate), one full
# default run inside the sandbox, and a final SETUP COMPLETE verdict.
# Bash - baseline macOS stock /bin/bash 3.2, no bash4+ constructs.

# ============================================================
# Re-pin per asset: curl -fsSL <url> | sha256sum (macOS: shasum -a 256)
# ============================================================

OPENCODE_VERSION="2.2.7"
OPENCODE_SHA256_DARWIN_ARM64="8d4f90c5b23faa724ba1c877d8358072bbb6565c33b8d8b5dca7c7644c4de0bf"
OPENCODE_SHA256_DARWIN_X64="a2f1bd02c36e180d43999a70126212511ef67686345d600724dd93ea74de7601"
OPENCODE_SHA256_LINUX_ARM64="7e74ceb64fe5704ff2fdef3dee45866efcb580d71f182a6cae29606cad1f8b52"
OPENCODE_SHA256_LINUX_X64="d65935464f93f07913633f977cb99723af64eeff6ae7a822722ce89bedabdd45"

NONO_VERSION="0.81.0"
NONO_PACK_VERSION="0.4.2"
NONO_SHA256_AARCH64_APPLE_DARWIN="728b1deefbf6390c9b74fc982efbded1e1c4b37b99dcdefa2e07266dfef4d9e9"
NONO_SHA256_X86_64_APPLE_DARWIN="f795aa88faaf75975ffc600eb870e7c9f2b52ba2035df5087ec972a0252afd40"
NONO_SHA256_AARCH64_UNKNOWN_LINUX_GNU="a4d87ddb0917ef96224bcc41a2587318d7d0e92441e7ff454696e5980c9f7924"
NONO_SHA256_X86_64_UNKNOWN_LINUX_GNU="7ecc33ff9c349bdfa84b4496e7a7555f67bcc33f1e125c7df9efb653c6c4e569"

GAMS_VERSION="54.6.1"
GAMS_URL_LINUX_X64="https://d37drm4t2jghv5.cloudfront.net/distributions/54.6.1/linux/linux_x64_64_sfx.exe"
GAMS_SHA256_LINUX_X64="ac198c6262ec781b351336f4fa7fe7afe3316c5db5c0593ea2d4e7579fd34eb1"
GAMS_URL_DARWIN_ARM64="https://d37drm4t2jghv5.cloudfront.net/distributions/54.6.1/macosx_arm64/GAMS54.6.1.pkg"
GAMS_SHA256_DARWIN_ARM64="0cb71b9682952afac7a203bdad310c1090765435f4d92960ae680c029ed1223b"
GAMS_URL_DARWIN_X64="https://d37drm4t2jghv5.cloudfront.net/distributions/54.6.1/macosx/GAMS54.6.1.pkg"
GAMS_SHA256_DARWIN_X64="f02a339236ad969abe6e161eda0ee39422360d33249ab9d15fa667ce191e8276"

# macOS-only pinned installers (no Homebrew). Re-pin: pick the current
# release at the URL, then curl -fsSL <url> | shasum -a 256.
# The gfortran pkg installs into MAGPIE_GFORTRAN_DIR_NEW (/opt/gfortran):
# both the 12.2- and the 14.2-universal pkgs target that folder (R-macos
# release notes; confirmed by enumerating the 12.2 pkg payload). Only the
# long-superseded 6.x-era pkgs used /usr/local/gfortran.
GFORTRAN_VERSION="14.2"
GFORTRAN_URL="https://mac.r-project.org/tools/gfortran-14.2-universal.pkg"
GFORTRAN_SHA256="ec462d465f093eeee0623d2b5d327bd1038313b985034b766462957e36d7aadd"

R_VERSION="4.6.2"
R_URL_DARWIN_ARM64="https://cran.r-project.org/bin/macosx/sonoma-arm64/base/R-4.6.2-arm64.pkg"
R_SHA256_DARWIN_ARM64="a678b4db1fcd71b1b1cc58edcfa4a8d36ee012a02659dde9eab9366e93571157"
R_URL_DARWIN_X64="https://cran.r-project.org/bin/macosx/big-sur-x86_64/base/R-4.6.2-x86_64.pkg"
R_SHA256_DARWIN_X64="aa9b1dba09cc69710571ad93efba26a9bcb5a0098543dadc4bb8e419a423195e"

PANDOC_VERSION="3.14"
PANDOC_URL_DARWIN_ARM64="https://github.com/jgm/pandoc/releases/download/3.14/pandoc-3.14-arm64-macOS.pkg"
PANDOC_SHA256_DARWIN_ARM64="33f1049a362f782b2f2ee81d99d110d0283047312650ce1ab7f5c9116ec9ca51"
PANDOC_URL_DARWIN_X64="https://github.com/jgm/pandoc/releases/download/3.14/pandoc-3.14-x86_64-macOS.pkg"
PANDOC_SHA256_DARWIN_X64="145a39969291a8af79fe81037be3eb6e56511f0056b4dfd562571312f0b9b7c7"

# macOS R build libraries (I18, spec 6.10): the two autotools sources
# magpie_step_r_libs seeds into /opt/R/<arch>.
JPEGSRC_VERSION="9f"
JPEGSRC_URL="https://www.ijg.org/files/jpegsrc.v9f.tar.gz"
JPEGSRC_SHA256="04705c110cb2469caa79fb71fba3d7bf834914706e9641a4589485c1f832565b"
LIBPNG_VERSION="1.6.50"
LIBPNG_URL="https://download.sourceforge.net/libpng/libpng-1.6.50.tar.gz"
LIBPNG_SHA256="708f4398f996325819936d447f982e0db90b6b8212b7507e7672ea232210949a"

# ============================================================
# END PINNED BLOCK
# ============================================================

set -u

# Timing knobs (seconds) + disk tiers (GB, full run included).
# Env-overridable.
MAGPIE_DISK_WARN_GB="${MAGPIE_DISK_WARN_GB:-18}"
MAGPIE_DISK_ABORT_GB="${MAGPIE_DISK_ABORT_GB:-9}"
MAGPIE_RETRY_SECS="${MAGPIE_RETRY_SECS:-10}"
MAGPIE_RETRY_SECS2="${MAGPIE_RETRY_SECS2:-30}"
MAGPIE_PASS_SECS="${MAGPIE_PASS_SECS:-30}"
MAGPIE_KEEPALIVE_SECS="${MAGPIE_KEEPALIVE_SECS:-60}"
MAGPIE_SUDO_RETRY_SECS="${MAGPIE_SUDO_RETRY_SECS:-2}"

# Clone source. Variable only so the offline test harness can point
# it at a local repository.
MAGPIE_MAGPIE_URL="${MAGPIE_MAGPIE_URL:-https://github.com/magpiemodel/magpie.git}"

# gfortran pkg target (macOS): the folder the 12.2- AND 14.2-universal
# pkgs install into, and where a modern R's FC lives. Variables only so
# the offline test harness can fake the pkg install dirs.
MAGPIE_GFORTRAN_DIR_NEW="${MAGPIE_GFORTRAN_DIR_NEW:-/opt/gfortran}"

# Legacy gfortran tree: target of the long-superseded 6.x-era pkgs.
# Probe dir and profile read entry only - this script never installs
# there; a machine that already has it has a usable gfortran.
MAGPIE_GFORTRAN_DIR="${MAGPIE_GFORTRAN_DIR:-/usr/local/gfortran}"

# macOS pkg framework resources folder: the GAMS binaries and - when
# a gamslice.txt sits there - the gamslice GAMS reads there first
# (spec 6.6). Variable only so the offline harness can fake the tree.
MAGPIE_GAMS_FRAMEWORK_DIR="${MAGPIE_GAMS_FRAMEWORK_DIR:-/Library/Frameworks/GAMS.framework/Resources}"

# Compiler trees the sandboxed renv builds need readable+executable:
# the gcc drivers in /usr/bin are covered by nono's system groups,
# but they posix_spawn cc1/cc1plus/f951 from /usr/libexec/gcc and
# collect2 from /usr/lib/gcc, and the preprocessor reads /usr/include
# - all outside those groups (verified by an actual denied compile).
# Space-separated, existence-gated; variables so the harness can
# point them at fake dirs.
MAGPIE_TOOLCHAIN_DIRS="${MAGPIE_TOOLCHAIN_DIRS-/usr/libexec/gcc /usr/lib/gcc /usr/include}"
MAGPIE_TOOLCHAIN_DIRS_DARWIN="${MAGPIE_TOOLCHAIN_DIRS_DARWIN-/Library/Developer/CommandLineTools}"

# macOS CLT SDK folder: candidate SDKs for the SDK pin probe (6.9);
# variable so the harness can point it at fake SDK trees.
MAGPIE_MAC_SDKS_DIR="${MAGPIE_MAC_SDKS_DIR-/Library/Developer/CommandLineTools/SDKs}"

# dpkg's package status DB: readable so start.R's requirements check
# (dpkg-query) sees the installed system libraries instead of
# reporting them missing. Harness-overridable like the toolchain.
MAGPIE_DPKG_DIRS="${MAGPIE_DPKG_DIRS-/var/lib/dpkg}"

# Where the OS keeps R's own config files. On Debian/Ubuntu that is /etc/R, the
# folder the R home's etc/ entries symlink to, and the sandbox has to read it
# or R cannot start at all (I23). Overridable so the harness can point it at a
# folder it owns.
MAGPIE_R_ETC_DIR="${MAGPIE_R_ETC_DIR-/etc/R}"

# Work dir for EVERYTHING this script writes: log, lock, keep-alive
# pidfile, downloads, the full-run marker, the 9P relocation copy and
# the handle file. ~/magpie is reserved for the clone plus the
# repo-native artifacts the repo itself produces (renv/, output/, ...).
# Derived from $HOME, so the offline harness's fake HOME scopes every
# path automatically.
MAGPIE_SETUP_DIR="$HOME/setup-magpie"
MAGPIE_HANDLE_FILE="$MAGPIE_SETUP_DIR/.magpie-course-handle"

# The readiness gate's child log (work dir, started fresh per gate
# cycle and delimited per pass): the probe and the repair stream here.
# Their reason for giving up sits among hundreds of download lines, so
# the post cannot rely on a positional log tail to carry it (I18, same
# lesson as the run renv log).
MAGPIE_GATE_CHILD_LOG="$MAGPIE_SETUP_DIR/.setup-gate-child.log"

# Bounded tail of the PREVIOUS gate call, kept when a run calls the gate
# again (see magpie_gate_rotate_child_log). Same work dir, never posted.
MAGPIE_GATE_CHILD_LOG_PREV="$MAGPIE_GATE_CHILD_LOG.prev"

# Bump when the generated magpie-profile content changes: profiles
# written by an older script version are detected by the marker in
# meta.description and regenerated (old copy kept as .bak). 11 moved
# the read_file entries (relocated script copy + handle file) into
# $MAGPIE_SETUP_DIR. 12 resolves the GAMS sysdir like the licence
# step does (symlink followed) and grants it on macOS as well.
MAGPIE_PROFILE_SCHEMA="12"

# Deterministic madrat mainfolder + renv cache folder. The nono profile
# allows writes in them and the sandboxed children get them passed in,
# so the values stay fixed (not env-overridable).
MADRAT_MAINFOLDER="$HOME/.madrat"
RENV_PATHS_CACHE="$HOME/.cache/R/renv"
export MADRAT_MAINFOLDER RENV_PATHS_CACHE

# Licence-free mode: --no-course-licence (or the same variable in the
# environment) declares that no course gamslice is present, so the free
# demo licence is expected. Exported: the sandbox gate child and the
# pass-2 re-exec must run under the same declaration.
# MAGPIE_SOLVE_UNTESTED is what the checks record when that mode meets a
# demo banner: the licence, not the flag, is what keeps the solve away.
MAGPIE_NO_COURSE_LICENCE="${MAGPIE_NO_COURSE_LICENCE:-}"
MAGPIE_SOLVE_UNTESTED=""
export MAGPIE_NO_COURSE_LICENCE

# ---------------- screen, log ----------------

magpie_now() {
  date +%H:%M:%S
}

# Screen output: fd 4 is the real terminal (saved at entry).
magpie_say() {
  printf '%s\n' "$1" >&4
}

# Heads-up before a slow step that actually runs.
magpie_say_progress() {
  magpie_say "[$(magpie_now)] - installing $1, $2..."
}

# Everything else goes to the log (main's stdout).
magpie_log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$1"
}

# ---------------- code name + live feed ----------------

# One small pseudo-random number from the system entropy source.
magpie_rand() {
  r=$(od -An -tu2 -N2 /dev/urandom | tr -d ' ')
  if [ -z "$r" ]; then
    r=7
  fi
  printf '%s\n' "$r"
}

# First 12 hex of the file's sha256 ("" if the tools are missing).
# The two teacher fill-ins are MASKED before hashing, so every filled
# copy of one build shares one hash: the STATUS_URL line (WebDAV
# credentials) becomes a constant, the COURSE_GAMSLICE heredoc body
# (pasted licence) is dropped with only its markers kept. A truncated
# licence loses the closing marker and still hashes differently; edits
# or truncation anywhere else do too. awk is already required by
# magpie_sanitize, so the sandbox profile gains nothing new.
# uname, not $MAGPIE_OS: runs before the OS is set.
magpie_setup_version() {
  if [ ! -f "$1" ] || [ ! -r "$1" ]; then
    return 0
  fi
  command -v awk >/dev/null 2>&1 || return 0
  awk '
    /^STATUS_URL=/ { print "STATUS_URL=\"<FEED>\""; next }
    /^[ \t]*cat <<.COURSE_GAMSLICE.$/ { print; fill = 1; next }
    fill { if (/^COURSE_GAMSLICE$/) { fill = 0; print } next }
    { print }
  ' "$1" | {
    if [ "$(uname)" = "Darwin" ]; then
      shasum -a 256 2>/dev/null
    else
      sha256sum 2>/dev/null
    fi
  } | cut -d ' ' -f 1 | cut -c1-12
}

# magpie_pick <r1> <r2> <animal>...: Animal+3digits from two randoms.
magpie_pick() {
  r1=$1
  r2=$2
  shift 2
  idx=$((r1 % $# + 1))
  num=$((100 + r2 % 900))
  i=0
  for a
  do
    i=$((i + 1))
    if [ "$i" = "$idx" ]; then
      printf '%s%s\n' "$a" "$num"
      return 0
    fi
  done
  return 1
}

# Handle file = Animal+3digits, created once, reused forever. Internal
# per-machine id for feed posts and the username replacement; no prompt.
magpie_init_handle() {
  if [ -f "$MAGPIE_HANDLE_FILE" ]; then
    MAGPIE_HANDLE=$(cat "$MAGPIE_HANDLE_FILE" 2>/dev/null || true)
    if [ -n "$MAGPIE_HANDLE" ]; then
      return 0
    fi
    # Present but unreadable or empty (a sandboxed child with a stale
    # profile): fall through and run under a fresh name instead of an
    # empty one.
  fi
  new_handle=$(magpie_pick "$(magpie_rand)" "$(magpie_rand)" \
    Fox Otter Zebra Gecko Panda Koala Walrus Lynx Heron Bison \
    Mantis Puffin Cobra Yak Lemur Impala Orca Badger Falcon Manatee \
    Tapir Sloth Okapi Pangolin Narwhal Coyote Ibex Quokka Dingo Gibbon \
    Tarsier Jerboa Kestrel Marmot Ocelot Platypus Rhea Urchin Vulture \
    Wombat Toad Crane Hare Eagle Snake Turtle Parrot Hedgehog Beaver \
    Llama Alpaca Toucan Pelican Ferret)
  # Atomic first creation: two concurrent first runs converge on one
  # name; the loser keeps the winner's handle. An EMPTY or UNREADABLE
  # existing file (stale-profile child) still yields the fresh name:
  # the creation failed because the file exists, so the read alone must
  # never decide - and no cat: error may reach the caller.
  if ! ( set -C; printf '%s\n' "$new_handle" > "$MAGPIE_HANDLE_FILE" ) 2>/dev/null; then
    MAGPIE_HANDLE=$(cat "$MAGPIE_HANDLE_FILE" 2>/dev/null || true)
    if [ -z "$MAGPIE_HANDLE" ]; then
      MAGPIE_HANDLE=$new_handle
    fi
    return 0
  fi
  MAGPIE_HANDLE=$new_handle
}

# Log-only: the code name reaches the student on screen in the
# `system: ... | code name: ...` check header and in the failure
# verdict, so greeting them with it would only add a line.
magpie_greet() {
  magpie_init_handle
  magpie_log "reporting status as $MAGPIE_HANDLE"
}

# The account's real name from the user database ("" if unavailable).
magpie_realname() {
  if [ "$(uname)" = "Darwin" ]; then
    command -v dscacheutil >/dev/null 2>&1 || return 0
    dscacheutil -q user -a "$(id -un 2>/dev/null)" 2>/dev/null \
      | sed -n 's/^realname: //p' | head -n 1
  else
    command -v getent >/dev/null 2>&1 || return 0
    getent passwd "$(id -u)" 2>/dev/null | cut -d: -f5 | cut -d, -f1
  fi
}

# PII choke point for every feed upload: replaces $HOME, hostname and
# username. The username becomes the code name (same token as the feed
# header). Best effort against arbitrary child output; order matters
# (a hostname can contain the username). Literal, token-boundary
# matching: no regex metachars, and short names like "pi" never hit
# inside unrelated words. The ".local" suffix (macOS mDNS hostnames) is
# filtered in both shapes; the real name too, when the OS exposes it.
magpie_sanitize() {
  awk -v home="$HOME" -v host="$(uname -n 2>/dev/null)" \
    -v user="$(id -un 2>/dev/null)" -v real="$(magpie_realname)" \
    -v handle="${MAGPIE_HANDLE:-unknown}" '
  function litrep(s, old, new,   p, b, a, out) {
    if (length(old) < 2) {
      return s
    }
    out = ""
    while ((p = index(s, old)) > 0) {
      b = (p == 1) ? "" : substr(s, p - 1, 1)
      a = substr(s, p + length(old), 1)
      out = out substr(s, 1, p - 1)
      if (b ~ /[A-Za-z0-9._-]/ || a ~ /[A-Za-z0-9._-]/) {
        out = out old
      } else {
        out = out new
      }
      s = substr(s, p + length(old))
    }
    return out s
  }
  {
    line = litrep($0, home, "~")
    line = litrep(line, host, "HOST")
    if (host ~ /\.local$/) {
      line = litrep(line, substr(host, 1, length(host) - 6), "HOST")
    }
    if (length(real) >= 3) {
      line = litrep(line, real, handle)
    }
    line = litrep(line, user, handle)
    print line
  }'
}

# Feed reachable? magpie_report silently skips without these, and
# magpie_fail must know: with no receiver the diagnostics stay on the
# student's screen instead of vanishing into the log.
magpie_feed_on() {
  [ -n "$STATUS_URL" ] && command -v curl >/dev/null 2>&1
}

# The script name for the report's file= field: neutralized (no '|', no
# control characters, no newlines) and capped, so it can never split or
# replace a post line. Unset variable falls back to the invoked file.
magpie_report_name() {
  name=${MAGPIE_REPORT_FILE:-}
  if [ -z "$name" ]; then
    name=$(basename -- "$0")
  fi
  # Basename again: a value arriving through the environment may be a
  # full path, and the field must never carry a directory part.
  name=$(basename -- "$name")
  # LC_ALL=C: cut -c counts bytes, not characters (a UTF-8 locale on
  # macOS or Linux would cap at 40 characters = up to 160 bytes).
  clean=$(printf '%s' "$name" | tr -d '|[:cntrl:]' | LC_ALL=C cut -c1-40)
  printf '%s\n' "${clean:-unknown}"
}

# magpie_report "<text>": one upload into the feed folder, text may be
# multi-line. Header: "<handle> | <OS arch> | v<file hash> | <text> |
# file=<script name>"; the file field trails because parsers key 1-4.
# The body is sanitized here and only then capped to 3200 B (the cap
# sits behind the sanitizer: replacements can lengthen the body); the
# header and the file field ride on top, so the whole post stays inside
# the upload budget. Never fails the caller. -T sends PUT with a real
# Content-Length. The upload name holds date, time, pid and a per-run
# counter, so a PUT can never replace an earlier post (PUT overwrites
# on the WebDAV target). The target resolves ONCE and a lost first
# attempt is retried against that same name - an overwrite, never a
# second post; a second failure stays silent too.
magpie_report() {
  if ! magpie_feed_on; then
    return 0
  fi
  post_file=$(mktemp 2>/dev/null) || return 0
  MAGPIE_REPORT_SEQ=$((${MAGPIE_REPORT_SEQ:-0} + 1))
  text=$(printf '%s' "$1" | magpie_sanitize | head -c 3200)
  printf '%s | %s %s | v%s | %s | file=%s' "${MAGPIE_HANDLE:-unknown}" \
    "$(uname -s)" "$(uname -m)" "${MAGPIE_SETUP_VERSION:-unknown}" "$text" \
    "$(magpie_report_name)" | magpie_sanitize > "$post_file"
  target="$STATUS_URL/${MAGPIE_HANDLE:-unknown}-$(date +%Y%m%d-%H%M%S)-$$-$MAGPIE_REPORT_SEQ.log"
  curl -m 5 -s -o /dev/null -T "$post_file" "$target" \
    || curl -m 5 -s -o /dev/null -T "$post_file" "$target" || true
  rm -f "$post_file"
  return 0
}

# ---------------- error handling ----------------

magpie_sys_string() {
  # uname, not $MAGPIE_OS: magpie_fail can run before the OS is set.
  if [ "$(uname)" = "Darwin" ]; then
    printf 'macOS %s\n' "$(sw_vers -productVersion 2>/dev/null)"
  else
    grep PRETTY_NAME /etc/os-release 2>/dev/null | cut -d '"' -f 2
  fi
}

# Final verdict: one screen verdict + feed post (log tail included) +
# exit 1. When the R library gate decided this failure, the repair lines it
# read ride along in the post and on screen (I18). No AI help block and no
# setup-help.txt: the student sends the code name, the TA reads the feed and
# this machine's log.
# Fix hints stay inside the step text (that is where the WSL/sudo hints
# already live). $1 step text, $2 check results ("").
magpie_fail() {
  step=$1
  results=${2:-}
  MAGPIE_FAIL_POSTED=1
  # What the verdict may claim about passes: "(twice, reproducible)" is
  # honest ONLY when the same step already failed pass 1 (the name
  # arrives through MAGPIE_PASS1_STEP); any other pass-2 failure says
  # what the retry was after, a first-pass failure says nothing.
  repro=""
  if [ "${MAGPIE_PASS:-1}" = "2" ]; then
    if [ -n "$step" ] && [ "$step" = "${MAGPIE_PASS1_STEP:-}" ]; then
      repro=" (twice, reproducible)"
    elif [ -n "${MAGPIE_PASS1_STEP:-}" ]; then
      repro=" (pass 2, after: $MAGPIE_PASS1_STEP)"
    else
      repro=" (pass 2)"
    fi
  fi
  logfile="$MAGPIE_SETUP_DIR/setup-log.txt"
  # The tails ride along (capped): whoever reads the feed needs the
  # context, not just the step name. The cap stays small because the
  # machines that fail are the ones whose upload may not fit through
  # their own link, so order matters most: the run's renv log comes
  # BEFORE the setup log tail, because it holds the one error the
  # console never shows (a damaged download, I17), while the setup tail
  # usually repeats what the step name already says. The SDK pin
  # decision travels too: without it a mac failure cannot be read as
  # "pin worked", "pin never fired" or "nothing links at all".
  renvlog=$(magpie_run_renv_log)
  detail=$(
    {
      printf 'System: %s | %s | code name: %s\n' \
        "$(magpie_sys_string)" "$(uname -m)" "${MAGPIE_HANDLE:-unknown}"
      if [ -n "${MAGPIE_GATE_FACTS:-}" ]; then
        # I22: the machine the lines below were produced on - a compiler
        # error without its toolchain is not diagnosable from 1000 km
        # away. Above the gate section on purpose: under the byte cap the
        # generic log tail is what dies, so the facts never squeeze out
        # the repair lines or the compiler excerpt, and are never
        # squeezed out by them.
        printf -- '--- gate machine facts ---\n'
        printf '%s\n' "$MAGPIE_GATE_FACTS"
      fi
      if [ -n "${MAGPIE_SDK_PIN_DONE:-}" ]; then
        if [ -n "${MAGPIE_SDK_PIN:-}" ]; then
          printf 'sdk pin: adopted %s\n' "$MAGPIE_SDK_PIN"
        elif [ -n "${MAGPIE_SDK_PIN_NOLINK:-}" ]; then
          printf 'sdk pin: no installed SDK links - continuing unpinned\n'
        else
          printf 'sdk pin: default toolchain links\n'
        fi
      fi
      if [ -n "$results" ]; then
        printf 'CHECK RESULTS:\n'
        printf '%s\n' "$results"
      else
        printf 'FAILED STEP%s: %s | %s\n' \
          "$repro" "$step" "$(tail -n 1 "$logfile" 2>/dev/null)"
      fi
      if [ -n "$renvlog" ]; then
        printf -- '--- last 12 run renv log lines ---\n'
        tail -n 12 "$renvlog" 2>/dev/null
      fi
      if [ -n "${MAGPIE_GATE_DETAIL:-}" ]; then
        # The R library gate's own reason (I18): renv reports a failed
        # install and exits 0, so this is the only place the cause is
        # written down for the reader of the feed. The compiler excerpt
        # goes FIRST inside the section (I22): when the 3200-byte cap
        # bites, the generic log tail below dies before the gate
        # section, and the excerpt before that dies last of all.
        printf -- '--- R library repair lines ---\n'
        if [ -n "${MAGPIE_GATE_EXCERPT:-}" ]; then
          printf '%s\n' "$MAGPIE_GATE_EXCERPT"
        fi
        printf '%s\n' "$MAGPIE_GATE_DETAIL"
      fi
      printf -- '--- last 25 log lines ---\n'
      tail -n 25 "$logfile" 2>/dev/null
    } | head -c 3200
  )
  magpie_report "setup: FAIL $step
$detail"
  magpie_say ""
  magpie_say "SETUP FAILED${repro}: $step"
  if [ -n "$results" ]; then
    printf '%s\n' "$results" >&4
  fi
  if [ -n "${MAGPIE_GATE_DETAIL:-}" ]; then
    # The student sees the reason too, not only that something failed.
    printf '%s\n' "$MAGPIE_GATE_DETAIL" >&4
  fi
  if ! magpie_feed_on; then
    # Offline (or no curl): no feed for the TA to read, so the log tail
    # has to reach the screen instead.
    magpie_say "--- last 25 log lines ---"
    tail -n 25 "$logfile" >&4 2>/dev/null
  fi
  magpie_say "  your code name: ${MAGPIE_HANDLE:-unknown} - tell the TA this"
  magpie_say "  everything else: $logfile"
  exit 1
}

# Step still failing after retries: pass 1 -> one retry pass in a fresh
# process; pass 2 -> the failure verdict. Never a third pass.
magpie_step_failed() {
  step=$1
  magpie_log "step failed after retries: $step"
  if [ "${MAGPIE_PASS:-1}" = "2" ]; then
    magpie_fail "$step"
  fi
  magpie_report "setup: retry pass 2 after: $step"
  magpie_say "[$(magpie_now)] - something failed, retrying automatically in $MAGPIE_PASS_SECS s"
  sleep "$MAGPIE_PASS_SECS"
  if [ -n "${MAGPIE_SELF:-}" ]; then
    MAGPIE_PASS=2
    export MAGPIE_PASS
    # Pass 2 must know WHICH step sent it here: that is what lets the
    # verdict tell "the same step again" from "something else now".
    MAGPIE_PASS1_STEP="$step"
    export MAGPIE_PASS1_STEP
    # The new process must start with the real terminal, not the log.
    exec 1>&4 2>&4
    exec bash "$MAGPIE_SELF"
  fi
  MAGPIE_PASS=2
  MAGPIE_PASS1_STEP="$step"
  magpie_setup_path
  exit 1
}

# retry N cmd args... - N attempts, wait between attempts.
magpie_retry() {
  count=$1
  shift
  attempt=0
  while :
  do
    attempt=$((attempt + 1))
    magpie_log "attempt $attempt/$count: $*"
    if "$@"; then
      return 0
    fi
    if [ "$attempt" -ge "$count" ]; then
      return 1
    fi
    if [ "$attempt" -eq 1 ]; then
      sleep "$MAGPIE_RETRY_SECS"
    else
      sleep "$MAGPIE_RETRY_SECS2"
    fi
  done
}

# ---------------- sudo ----------------

magpie_start_keepalive() {
  pidfile="$MAGPIE_SETUP_DIR/.keepalive.pid"
  old=$(cat "$pidfile" 2>/dev/null || echo "")
  if [ -n "$old" ] && kill -0 "$old" 2>/dev/null; then
    return 0
  fi
  # 720 ticks (12 h cap) - long enough that no install step re-prompts;
  # the loop also ends once this script's process is gone. Watch $$,
  # not $PPID: bash keeps $PPID at the OUTER parent inside a subshell.
  owner=$$
  (
    trap - EXIT INT TERM
    parent=$owner
    i=0
    while [ "$i" -lt 720 ] && kill -0 "$parent" 2>/dev/null; do
      sleep "$MAGPIE_KEEPALIVE_SECS"
      sudo -n true >/dev/null 2>&1 || true
      i=$((i + 1))
    done
  ) >/dev/null 2>&1 &
  printf '%s\n' "$!" > "$pidfile"
}

# Ask once, blind; retry loop; keep-alive only when a prompt happened.
magpie_sudo_warm() {
  if sudo -n true 2>/dev/null; then
    return 0
  fi
  magpie_say "Your administrator password is asked now. Type it blind - nothing shows on screen."
  round=0
  while [ "$round" -lt 6 ]; do
    if sudo -v; then
      magpie_start_keepalive
      return 0
    fi
    round=$((round + 1))
    magpie_say "Password not accepted - try again"
    sleep "$MAGPIE_SUDO_RETRY_SECS"
  done
  magpie_fail "password was never accepted"
}

# ---------------- 9P relocation ----------------

# Students run this file from /mnt/c/Users/.../Downloads - a Windows
# drive WSL mounts via 9P (stat: v9fs). Landlock cannot reliably
# enforce on 9P, so a sandboxed re-execution of the script from there
# makes nono warn and can deny reads at random. The original stays
# untouched; everything that crosses into the sandbox (read_file
# entry, gate child, pass-2 re-exec) uses a native copy instead.
magpie_native_self_copy() {
  if [ -z "$MAGPIE_SELF" ]; then
    return 0
  fi
  # GNU stat -c; macOS stat takes -f %T without -c and fails here ->
  # no relocation there (and never v9fs anyway).
  fstype=$(stat -f -c %T "$MAGPIE_SELF" 2>/dev/null) || return 0
  case $fstype in
    v9fs|9p) ;;
    *) return 0 ;;
  esac
  dest="$MAGPIE_SETUP_DIR/self/setup-magpie.sh"
  # Without the native copy the sandboxed steps would still read the
  # 9P file (random denials, nono warnings). Rare - the folder sits in
  # the work dir, which is writable in every run that got this far -
  # but when folder or copy fails, the log has to say so. The teacher's
  # copy of this script carries the feed credentials and the licence,
  # and 9P sources are world-readable with a default 022 umask - so
  # folder (700) and copy (600) are forced private on EVERY relocation
  # (cp -f recreates the file, a one-time chmod would not survive
  # reruns). The parent folder itself comes from the work-dir mkdir in
  # magpie_entry; only self/ is created and locked down here.
  if mkdir -p "$MAGPIE_SETUP_DIR/self" 2>/dev/null \
    && chmod 700 "$MAGPIE_SETUP_DIR/self" 2>/dev/null \
    && cp -f "$MAGPIE_SELF" "$dest" 2>/dev/null \
    && chmod 600 "$dest" 2>/dev/null; then
    MAGPIE_SELF=$dest
    magpie_log "script run from a Windows drive (9P) - sandboxed steps use $dest"
  else
    magpie_log "9P relocation copy failed - sandboxed steps still use the Windows path"
  fi
}

# ---------------- legacy state sweep ----------------

# Older script versions kept ALL course state under ~/magpie. That
# folder is the clone's home now, so every normal run sweeps it clean:
# state worth keeping is MOVED into the work dir (log history: append
# when both exist; a work-dir marker always wins and the old copy is
# dropped), junk with no value at a new path is DELETED. Best-effort
# throughout (2>/dev/null, || true) - the sweep never fails a setup.
# It matches EXACTLY these names (plus the setup-dl-* glob): a stray
# unknown file is left where it is, so the clone guard still reacts to
# it exactly as before.
magpie_sweep_legacy() {
  old="$HOME/magpie"
  if [ -f "$old/setup-log.txt" ]; then
    if [ -f "$MAGPIE_SETUP_DIR/setup-log.txt" ]; then
      cat "$old/setup-log.txt" >> "$MAGPIE_SETUP_DIR/setup-log.txt" \
        2>/dev/null || true
      rm -f "$old/setup-log.txt" 2>/dev/null || true
    else
      mv "$old/setup-log.txt" "$MAGPIE_SETUP_DIR/setup-log.txt" \
        2>/dev/null || true
    fi
  fi
  for kept in .setup-fullrun-ok .setup-finished; do
    if [ -f "$old/$kept" ]; then
      if [ -f "$MAGPIE_SETUP_DIR/$kept" ]; then
        rm -f "$old/$kept" 2>/dev/null || true
      else
        mv "$old/$kept" "$MAGPIE_SETUP_DIR/$kept" 2>/dev/null || true
      fi
    fi
  done
  # setup-magpie.sh also consolidated the hidden internal state: the
  # code name MOVES to the work dir when no new handle exists yet
  # (existing names must survive), and the old relocation folder goes
  # - the copy regenerates on demand.
  if [ -f "$HOME/.magpie-course-handle" ] && [ ! -f "$MAGPIE_HANDLE_FILE" ]; then
    mv "$HOME/.magpie-course-handle" "$MAGPIE_HANDLE_FILE" 2>/dev/null || true
  fi
  rm -rf "$HOME/.magpie-course" 2>/dev/null || true
  rm -f "$old"/setup-dl-* "$old/opencode-dl.tgz" "$old/nono-dl.tar.gz" \
    "$old/setup-help.txt" "$old/setup-help-profile.json" \
    "$old/.keepalive.pid" 2>/dev/null || true
  rm -rf "$old/opencode-extract" "$old/nono-extract" "$old/.setup.lock" \
    2>/dev/null || true
  return 0
}

# ---------------- lock + traps ----------------

magpie_arm_traps() {
  trap 'exit 130' INT TERM
  trap 'magpie_cleanup' EXIT
}

magpie_stop_keepalive() {
  pidfile="$MAGPIE_SETUP_DIR/.keepalive.pid"
  if [ -f "$pidfile" ]; then
    pid=$(cat "$pidfile" 2>/dev/null || echo "")
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
      kill "$pid" 2>/dev/null
    fi
    rm -f "$pidfile"
  fi
  # Killing the refresher alone is not enough: sudo remembers the
  # password for minutes after. -k drops the cached credential (never
  # prompts itself) so no warm sudo survives into a sandboxed run.
  command -v sudo >/dev/null 2>&1 && sudo -k >/dev/null 2>&1 || true
}

# A crash must leave no foreign files behind: the owner's EXIT cleanup
# removes its downloads and the lock from the work dir. Only the lock
# owner may clean: a second window that exits with "already running"
# must not touch the FIRST run's downloads or keep-alive. keep-alive
# and setup-dl-* only ever exist once the lock is held, so ownership
# gating loses nothing.
magpie_cleanup() {
  # Unexpected exit: report it - a silent crash would look like a
  # healthy run on the feed. 0/130 = clean/abort, 1 after a FAIL post
  # is magpie_fail's own exit; the check-only child reports via the
  # gate instead.
  code=$?
  if [ -z "${MAGPIE_CHECK_ONLY:-}" ] && [ "$code" != 0 ] && [ "$code" != 130 ] \
    && { [ "$code" != 1 ] || [ "${MAGPIE_FAIL_POSTED:-}" != 1 ]; }; then
    magpie_report "$(printf 'setup: CRASH exit=%s\n%s' "$code" \
      "$(tail -n 10 "$MAGPIE_SETUP_DIR/setup-log.txt" 2>/dev/null | head -c 3200)")"
  fi
  lock="$MAGPIE_SETUP_DIR/.setup.lock"
  # A sandbox gate child never holds the lock, and that sandbox cannot see
  # the work dir: skip the pid read there (nothing left to decide).
  if [ -z "${MAGPIE_CHECK_ONLY:-}" ] \
  && [ -f "$lock/pid" ] && [ "$(cat "$lock/pid" 2>/dev/null)" = "$$" ]; then
    magpie_stop_keepalive
    for leftover in "$MAGPIE_SETUP_DIR"/setup-dl-*; do
      rm -f "$leftover"
    done
    rm -rf "$lock"
  fi
}

magpie_take_lock() {
  lock="$MAGPIE_SETUP_DIR/.setup.lock"
  if mkdir "$lock" 2>/dev/null; then
    printf '%s\n' "$$" > "$lock/pid"
    magpie_arm_traps
    return 0
  fi
  pid=$(cat "$lock/pid" 2>/dev/null || echo "")
  if [ "$pid" = "$$" ]; then
    magpie_arm_traps
    return 0
  fi
  if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
    magpie_say "setup is already running in another window"
    exit 0
  fi
  rm -rf "$lock" 2>/dev/null
  if ! mkdir "$lock" 2>/dev/null; then
    magpie_fail "setup lock could not be created"
  fi
  printf '%s\n' "$$" > "$lock/pid"
  magpie_arm_traps
}

# ---------------- disk + pins ----------------

# Two tiers: below ABORT the failure verdict stops the run; below WARN the
# feed sees a warning but the run continues.
magpie_check_disk() {
  free_kb=$(df -Pk "$MAGPIE_SETUP_DIR" | awk 'NR==2 {print $4}')
  free_gb=$((free_kb / 1024 / 1024))
  if [ "$free_gb" -lt "$MAGPIE_DISK_ABORT_GB" ]; then
    if [ "$MAGPIE_OS" = "darwin" ]; then
      magpie_fail "low disk (${free_gb} GB free - empty the Trash and delete big files)"
    fi
    magpie_fail "low disk (${free_gb} GB free - free space in WINDOWS (C: drive) first)"
  fi
  if [ "$free_gb" -lt "$MAGPIE_DISK_WARN_GB" ]; then
    magpie_say "WARNING: only $free_gb GB disk free - MAgPIE needs about $MAGPIE_DISK_WARN_GB GB."
    if [ "$MAGPIE_OS" = "darwin" ]; then
      magpie_say "Free space now (empty Trash, delete big downloads), then continue."
    else
      magpie_say "On WSL free space on the WINDOWS side (C: drive), not inside Ubuntu."
    fi
    magpie_report "setup: WARNING low disk ${free_gb}G"
  else
    magpie_log "disk: $free_gb GB free"
  fi
}

magpie_require_pins() {
  for v in "$OPENCODE_VERSION" "$OPENCODE_SHA256_DARWIN_ARM64" \
    "$OPENCODE_SHA256_DARWIN_X64" "$OPENCODE_SHA256_LINUX_ARM64" \
    "$OPENCODE_SHA256_LINUX_X64" "$NONO_VERSION" "$NONO_PACK_VERSION" \
    "$NONO_SHA256_AARCH64_APPLE_DARWIN" "$NONO_SHA256_X86_64_APPLE_DARWIN" \
    "$NONO_SHA256_AARCH64_UNKNOWN_LINUX_GNU" "$NONO_SHA256_X86_64_UNKNOWN_LINUX_GNU" \
    "$GAMS_VERSION" "$GAMS_URL_LINUX_X64" "$GAMS_SHA256_LINUX_X64" \
    "$GAMS_URL_DARWIN_ARM64" "$GAMS_SHA256_DARWIN_ARM64" \
    "$GAMS_URL_DARWIN_X64" "$GAMS_SHA256_DARWIN_X64" \
    "$GFORTRAN_VERSION" "$GFORTRAN_URL" "$GFORTRAN_SHA256" \
    "$R_VERSION" "$R_URL_DARWIN_ARM64" "$R_SHA256_DARWIN_ARM64" \
    "$R_URL_DARWIN_X64" "$R_SHA256_DARWIN_X64" \
    "$PANDOC_VERSION" "$PANDOC_URL_DARWIN_ARM64" "$PANDOC_SHA256_DARWIN_ARM64" \
    "$PANDOC_URL_DARWIN_X64" "$PANDOC_SHA256_DARWIN_X64" \
    "$JPEGSRC_VERSION" "$JPEGSRC_URL" "$JPEGSRC_SHA256" \
    "$LIBPNG_VERSION" "$LIBPNG_URL" "$LIBPNG_SHA256"; do
    if [ -z "$v" ] || [ "$v" = "TBD" ]; then
      magpie_fail "script incomplete: pinned versions/checksums missing"
    fi
  done
}

# ---------------- shared tool helpers ----------------

magpie_sha256() {
  if [ "$MAGPIE_OS" = "darwin" ]; then
    shasum -a 256 "$1" | cut -d ' ' -f 1
  else
    sha256sum "$1" | cut -d ' ' -f 1
  fi
}

magpie_curl() {
  curl -sS -fL --retry 4 --retry-delay 5 --retry-all-errors \
    --connect-timeout 15 --max-time 900 "$@"
}

# magpie_download url out expected_sha - reuse intact temp, else resume.
# An intact temp file (killed run after download, before cleanup) skips
# the request; a failed attempt drops the temp so no resume can wedge on
# a complete-but-wrong file (curl 416). Checksum decides correctness.
magpie_download() {
  if [ -f "$2" ] && [ "$(magpie_sha256 "$2")" = "$3" ]; then
    magpie_log "download skipped, temp file intact: $1"
    return 0
  fi
  if ! magpie_curl -C - -o "$2" "$1"; then
    rm -f "$2"
    magpie_log "download failed: $1"
    return 1
  fi
  if [ "$(magpie_sha256 "$2")" != "$3" ]; then
    magpie_log "checksum mismatch: $1"
    rm -f "$2"
    return 1
  fi
  return 0
}

# True when an rc PATH line already carries dir as its own entry. A
# plain substring grep would also match comments and longer paths
# ("/usr/local/bin/foo" hiding "/usr/local/bin").
magpie_rc_has_path() {
  awk -v d="$2" -v q="'" '
    $0 ~ /^[ \t]*#/ { next }
    !found && /PATH/ {
      s = $0
      while ((p = index(s, d)) > 0) {
        b = (p == 1) ? "" : substr(s, p - 1, 1)
        a = substr(s, p + length(d), 1)
        if ((b == ":" || b == "=" || b == "\"" || b == q || b == "/") &&
            (a == "" || a == ":" || a == "\"" || a == q)) {
          found = 1
          break
        }
        s = substr(s, p + length(d))
      }
    }
    END { exit !found }
  ' "$1" 2>/dev/null
}

# Appending to an rc whose last line has no final newline would merge
# the two lines and break both - close the open line first.
magpie_rc_newline() {
  if [ -s "$1" ] && [ -n "$(tail -c 1 "$1")" ]; then
    printf '\n' >> "$1"
  fi
}

# rc_add_path <rc> <dir>: one PATH line per dir, exported into this run.
magpie_rc_add_path() {
  rc=$1
  dir=$2
  touch "$rc" 2>/dev/null || true
  if magpie_rc_has_path "$rc" "$dir"; then
    export PATH="$dir:$PATH"
    return 1
  fi
  magpie_rc_newline "$rc"
  # shellcheck disable=SC2016  # $PATH must stay literal in the rc line.
  printf 'export PATH="%s:$PATH"\n' "$dir" >> "$rc"
  export PATH="$dir:$PATH"
  return 0
}

magpie_fix_bin_path() {
  bin=$1
  if command -v "$bin" >/dev/null 2>&1; then
    return 0
  fi
  for dir in "$HOME/.opencode/bin" "$HOME/.nono/bin" "$HOME/.local/bin" \
    /usr/local/bin /opt/homebrew/bin; do
    if [ -x "$dir/$bin" ]; then
      if magpie_rc_add_path "$MAGPIE_RC" "$dir"; then
        magpie_log "added $bin to PATH in $MAGPIE_RC (also active in this run)"
      fi
      return 0
    fi
  done
  magpie_fail "$bin binary not found after install (install step failed)"
}

magpie_resolve_opencode() {
  found=$(command -v opencode 2>/dev/null) || found=""
  if [ -n "$found" ]; then
    printf '%s\n' "$found"
    return 0
  fi
  if [ -x "$HOME/.opencode/bin/opencode" ]; then
    printf '%s\n' "$HOME/.opencode/bin/opencode"
    return 0
  fi
  return 1
}

magpie_resolve_nono() {
  found=$(command -v nono 2>/dev/null) || found=""
  if [ -n "$found" ]; then
    printf '%s\n' "$found"
    return 0
  fi
  if [ -x "$HOME/.nono/bin/nono" ]; then
    printf '%s\n' "$HOME/.nono/bin/nono"
    return 0
  fi
  return 1
}

# magpie_install_pkg <name> <url> <sha>: download a pinned .pkg under
# the work dir (setup-dl-*), install it system-wide. sudo only when it
# runs. The sha is re-checked right before sudo reads the file (root
# must never read a file that changed after verification).
magpie_install_pkg() {
  pkg="$MAGPIE_SETUP_DIR/setup-dl-$1.pkg"
  magpie_download "$2" "$pkg" "$3" || return 1
  if [ "$(magpie_sha256 "$pkg")" != "$3" ]; then
    magpie_log "checksum re-check failed before installer: $pkg"
    rm -f "$pkg"
    return 1
  fi
  magpie_sudo_warm || return 1
  if ! sudo installer -pkg "$pkg" -target /; then
    return 1
  fi
  rm -f "$pkg"
}

# ---------------- OS branches (before the tools) ----------------

magpie_apt_body() {
  magpie_sudo_warm || return 1
  # Lock timeout: WSL's unattended-upgrades can hold the dpkg lock
  # far past the step retries.
  sudo apt-get -o DPkg::Lock::Timeout=120 update || return 1
  sudo apt-get -o DPkg::Lock::Timeout=120 install -y -o Acquire::Retries=3 \
    git curl || return 1
  command -v git >/dev/null 2>&1 && command -v curl >/dev/null 2>&1
}

magpie_clt_body() {
  magpie_sudo_warm || return 1
  touch /tmp/.com.apple.dt.CommandLineTools.installondemand.txt
  label=$(softwareupdate --list 2>&1 \
    | sed -n 's/^[*[:space:]]*Label: //p' \
    | grep "Command Line Tools" | tail -n 1)
  if [ -z "$label" ]; then
    magpie_log "no Command Line Tools label in softwareupdate --list"
    return 1
  fi
  sudo softwareupdate --install "$label" || return 1
  git --version >/dev/null 2>&1
}

magpie_step_os_base() {
  if [ "$MAGPIE_OS" = "linux" ]; then
    if command -v git >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then
      magpie_log "git + curl present - apt not needed"
      return 0
    fi
    magpie_say_progress "git + curl" "about 1-2 min"
    if ! magpie_retry 3 magpie_apt_body; then
      magpie_step_failed "apt git curl"
    fi
    return 0
  fi
  if ! command -v curl >/dev/null 2>&1; then
    magpie_fail "system curl missing (/usr/bin/curl expected)"
  fi
  if xcode-select -p >/dev/null 2>&1 && command -v git >/dev/null 2>&1; then
    magpie_log "Xcode CLT + git present"
    return 0
  fi
  magpie_say_progress "Xcode Command Line Tools" "about 5-20 min, please wait"
  if ! magpie_retry 3 magpie_clt_body; then
    magpie_step_failed "Xcode Command Line Tools"
  fi
}

# ---------------- opencode ----------------

# exit 2: no AVX2 (baseline build). exit 3: musl libc. Both unsupported here.
magpie_opencode_target() {
  case $(uname -m) in
    arm64|aarch64) arch=arm64 ;;
    x86_64) arch=x64 ;;
    *) return 1 ;;
  esac
  if [ "$arch" = "x64" ]; then
    if [ "$MAGPIE_OS" = "linux" ]; then
      grep -q avx2 /proc/cpuinfo 2>/dev/null || return 2
    else
      [ "$(sysctl -n hw.optional.avx2_0 2>/dev/null)" = "1" ] || return 2
    fi
  fi
  if [ "$MAGPIE_OS" = "linux" ] && ldd --version 2>&1 | grep -qi musl; then
    return 3
  fi
  printf '%s-%s\n' "$MAGPIE_OS" "$arch"
}

magpie_install_opencode_body() {
  tmp="$MAGPIE_SETUP_DIR/opencode-dl.tgz"
  dir="$MAGPIE_SETUP_DIR/opencode-extract"
  rm -rf "$dir"
  mkdir -p "$dir" || return 1
  url="https://registry.npmjs.org/@opencode%2fcli-$MAGPIE_OC_TARGET/-/cli-$MAGPIE_OC_TARGET-$OPENCODE_VERSION.tgz"
  magpie_download "$url" "$tmp" "$MAGPIE_OC_SHA" || return 1
  tar -xzf "$tmp" -C "$dir" package/bin/opencode || return 1
  mkdir -p "$HOME/.opencode/bin"
  mv "$dir/package/bin/opencode" "$HOME/.opencode/bin/opencode" || return 1
  chmod 755 "$HOME/.opencode/bin/opencode"
  rm -rf "$dir"
  rm -f "$tmp"
}

magpie_install_opencode() {
  if magpie_resolve_opencode >/dev/null; then
    magpie_log "opencode: already installed - keeping it"
    magpie_fix_bin_path opencode
    return 0
  fi
  if ! MAGPIE_OC_TARGET=$(magpie_opencode_target); then
    magpie_fail "opencode: unsupported CPU/libc variant (no pinned build)"
  fi
  case $MAGPIE_OC_TARGET in
    darwin-arm64) MAGPIE_OC_SHA=$OPENCODE_SHA256_DARWIN_ARM64 ;;
    darwin-x64) MAGPIE_OC_SHA=$OPENCODE_SHA256_DARWIN_X64 ;;
    linux-arm64) MAGPIE_OC_SHA=$OPENCODE_SHA256_LINUX_ARM64 ;;
    linux-x64) MAGPIE_OC_SHA=$OPENCODE_SHA256_LINUX_X64 ;;
  esac
  magpie_say_progress "opencode" "about 1 min"
  if ! magpie_retry 3 magpie_install_opencode_body; then
    magpie_step_failed "opencode install"
  fi
  magpie_fix_bin_path opencode
  magpie_say "OK: opencode $OPENCODE_VERSION installed"
  magpie_report "setup: opencode installed"
}

# ---------------- nono ----------------

magpie_nono_triple() {
  case $(uname -m) in
    arm64|aarch64) rust=aarch64 ;;
    x86_64) rust=x86_64 ;;
    *) return 1 ;;
  esac
  if [ "$MAGPIE_OS" = "darwin" ]; then
    printf '%s-apple-darwin\n' "$rust"
  else
    printf '%s-unknown-linux-gnu\n' "$rust"
  fi
}

magpie_install_nono_body() {
  tmp="$MAGPIE_SETUP_DIR/nono-dl.tar.gz"
  dir="$MAGPIE_SETUP_DIR/nono-extract"
  rm -rf "$dir"
  mkdir -p "$dir" || return 1
  url="https://github.com/nolabs-ai/nono/releases/download/v$NONO_VERSION/nono-v$NONO_VERSION-$MAGPIE_NONO_TRIPLE.tar.gz"
  magpie_download "$url" "$tmp" "$MAGPIE_NONO_SHA" || return 1
  member=$(tar -tzf "$tmp" | grep -E '(^|/)nono$' | head -n 1)
  if [ -z "$member" ]; then
    magpie_log "no nono executable in archive listing"
    return 1
  fi
  tar -xzf "$tmp" -C "$dir" "$member" || return 1
  mkdir -p "$HOME/.nono/bin"
  # curl does not set the quarantine xattr, so Gatekeeper stays quiet.
  mv "$dir/$member" "$HOME/.nono/bin/nono" || return 1
  chmod 755 "$HOME/.nono/bin/nono"
  rm -rf "$dir"
  rm -f "$tmp"
}

magpie_install_nono() {
  if magpie_resolve_nono >/dev/null; then
    magpie_log "nono: already installed - keeping it"
    magpie_fix_bin_path nono
    return 0
  fi
  if ! MAGPIE_NONO_TRIPLE=$(magpie_nono_triple); then
    magpie_fail "nono: unsupported CPU architecture $(uname -m)"
  fi
  case $MAGPIE_NONO_TRIPLE in
    aarch64-apple-darwin) MAGPIE_NONO_SHA=$NONO_SHA256_AARCH64_APPLE_DARWIN ;;
    x86_64-apple-darwin) MAGPIE_NONO_SHA=$NONO_SHA256_X86_64_APPLE_DARWIN ;;
    aarch64-unknown-linux-gnu) MAGPIE_NONO_SHA=$NONO_SHA256_AARCH64_UNKNOWN_LINUX_GNU ;;
    x86_64-unknown-linux-gnu) MAGPIE_NONO_SHA=$NONO_SHA256_X86_64_UNKNOWN_LINUX_GNU ;;
  esac
  magpie_say_progress "nono" "about 1 min"
  if ! magpie_retry 3 magpie_install_nono_body; then
    magpie_step_failed "nono install"
  fi
  magpie_fix_bin_path nono
  magpie_say "OK: nono $NONO_VERSION installed"
  magpie_report "setup: nono installed"
}

# ---------------- opencode config ----------------

magpie_write_opencode_config() {
  file="$HOME/.config/opencode/opencode.json"
  mkdir -p "$HOME/.config/opencode" || return 1
  tmp=$(mktemp) || return 1
  cat > "$tmp" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "model": "hu/llm3",
  "providers": {
    "hu": {
      "name": "HU Berlin LLM3",
      "env": ["HU_API_KEY"],
      "package": "@opencode/ai/providers/openai-compatible",
      "settings": {
        "baseURL": "https://llm3-compute.cms.hu-berlin.de/v1"
      },
      "models": {
        "llm3": {
          "modelID": "llm3",
          "body": {
            "chat_template_kwargs": { "enable_thinking": true }
          }
        }
      }
    }
  }
}
EOF
  # Teacher/dev machines run a local vLLM endpoint (provider name
  # "vLLM PIK HPC") out of this very file: a config carrying that
  # marker is never overwritten, repair included (it short-circuits
  # the cmp/backup/mv block below). Students have no pre-existing
  # config by design, and the course config written here never
  # contains the string, so the guard can never shadow a
  # course-owned file.
  if [ -f "$file" ] && grep -qF "vLLM PIK HPC" "$file"; then
    magpie_log "vLLM PIK HPC config found - leaving $file untouched"
    rm -f "$tmp"
    return 0
  fi
  if [ -f "$file" ] && cmp -s "$tmp" "$file"; then
    magpie_log "opencode config already in place"
    rm -f "$tmp"
    return 0
  fi
  if [ -f "$file" ]; then
    cp "$file" "$file.bak"
    magpie_log "existing opencode config saved as $file.bak"
  fi
  mv "$tmp" "$file"
  magpie_log "wrote opencode config: $file"
}

# No launcher here, so students may start opencode from a fresh
# terminal later: the rc line must carry the placeholder key too.
magpie_register_hu_key() {
  touch "$MAGPIE_RC" 2>/dev/null || true
  if ! grep -q '^export HU_API_KEY=' "$MAGPIE_RC" 2>/dev/null; then
    magpie_rc_newline "$MAGPIE_RC"
    printf 'export HU_API_KEY="required-but-not-used"\n' >> "$MAGPIE_RC"
    magpie_log "HU_API_KEY exported to $MAGPIE_RC"
  fi
}

# The nono profile grants write to these two folders, so the folder tree
# must exist before any sandboxed child runs.
# tools::R_user_dir() folder trio (R's per-user cache/data/config
# roots). Packages write into them AT LOAD TIME (gdtools' font cache
# during ggiraph's lazy load died on exactly this), so the sandboxed
# children need them readable AND writable; magpie_register_caches
# creates them before the profile step.
magpie_r_user_dirs() {
  if [ "${MAGPIE_OS:-}" = "darwin" ]; then
    printf '%s\n' "$HOME/Library/Caches/org.R-project.R" \
      "$HOME/Library/Application Support/org.R-project.R" \
      "$HOME/Library/Preferences/org.R-project.R"
  else
    printf '%s\n' "$HOME/.cache/R" "$HOME/.local/share/R" "$HOME/.config/R"
  fi
}

magpie_register_caches() {
  mkdir -p "$MADRAT_MAINFOLDER" "$RENV_PATHS_CACHE" || return 1
  # Subshell + newline IFS: one mkdir per path (macOS "Application
  # Support" has a space) with no process substitution, and a failed
  # mkdir returns without leaving the modified IFS behind.
  ( IFS='
'
    for d in $(magpie_r_user_dirs); do
      mkdir -p "$d" || exit 1
    done ) || return 1
  touch "$MAGPIE_RC" 2>/dev/null || true
  if ! grep -q '^export MADRAT_MAINFOLDER=' "$MAGPIE_RC" 2>/dev/null; then
    magpie_rc_newline "$MAGPIE_RC"
    printf 'export MADRAT_MAINFOLDER="%s"\n' "$MADRAT_MAINFOLDER" >> "$MAGPIE_RC"
    magpie_log "MADRAT_MAINFOLDER exported to $MAGPIE_RC"
  fi
  if ! grep -q '^export RENV_PATHS_CACHE=' "$MAGPIE_RC" 2>/dev/null; then
    magpie_rc_newline "$MAGPIE_RC"
    printf 'export RENV_PATHS_CACHE="%s"\n' "$RENV_PATHS_CACHE" >> "$MAGPIE_RC"
    magpie_log "RENV_PATHS_CACHE exported to $MAGPIE_RC"
  fi
  # I18: renv 1.2.4 (the version magpie pins) rolls a failed package
  # install back by DELETING the whole project library. Non-transactional
  # installs keep every package that did build. Spec 6.10.
  if ! grep -q '^export RENV_CONFIG_INSTALL_TRANSACTIONAL=' "$MAGPIE_RC" 2>/dev/null; then
    magpie_rc_newline "$MAGPIE_RC"
    printf 'export RENV_CONFIG_INSTALL_TRANSACTIONAL="false"\n' >> "$MAGPIE_RC"
    magpie_log "RENV_CONFIG_INSTALL_TRANSACTIONAL exported to $MAGPIE_RC"
  fi
}

# ---------------- course tools ----------------

magpie_have_r() {
  command -v Rscript >/dev/null 2>&1 && \
    Rscript --vanilla -e 'quit(status = if (getRversion() >= "4.3") 0 else 1)' 2>/dev/null
}

# Reactive old-R verdict line (I20): prints "your R <found> is older
# than the course R <pin>" when the machine's R major/minor is below
# the pin, nothing otherwise. Fires ONLY where an install just failed
# (TinyTeX body, readiness gate) - never a check floor: macs on R 4.5.x
# are green and must stay untouched. Such an old macOS R pulls helpers
# from CRAN's contrib/4.<minor> binary trees, and the 4.3 tree's tinytex
# fetches the dead yihui.org prebuilt URL: retrying never fixes it, the
# fix is removing that R so the script installs the pin. macOS only -
# Linux R comes from apt and removing it would leave no R. Integer
# tests on the two leading components (bash 3.2, no `sort -V` -
# unreliable on BSD sort); an unresolvable version prints nothing (no
# old R to remove).
magpie_r_old_line() {
  if [ "$MAGPIE_OS" != "darwin" ]; then
    return 0
  fi
  rfound=$(Rscript --vanilla -e 'cat(as.character(getRversion()))' 2>/dev/null) || return 0
  case $rfound in
    *.*) ;;
    *) return 0 ;;
  esac
  rma=${rfound%%.*}
  rrest=${rfound#*.}
  rmi=${rrest%%.*}
  pma=${R_VERSION%%.*}
  prest=${R_VERSION#*.}
  pmi=${prest%%.*}
  case $rma$rmi in
    *[!0-9]*) return 0 ;;
  esac
  if [ "$rma" -lt "$pma" ] || \
    { [ "$rma" -eq "$pma" ] && [ "$rmi" -lt "$pmi" ]; }; then
    printf 'your R %s is older than the course R %s\n' "$rfound" "$R_VERSION"
  fi
}

# Removal howto for the old-R verdict (I20), said BEFORE the failing
# call (magpie_fail exits). Silent unless magpie_r_old_line produced a
# verdict line. Never a blind delete: names the resolved Rscript path
# and what the removal loses.
magpie_say_old_r_howto() {
  if [ -z "${MAGPIE_R_OLD_LINE:-}" ]; then
    return 0
  fi
  magpie_say "  remove that R and rerun this file - it installs R $R_VERSION itself:"
  magpie_say "    sudo rm -rf /Library/Frameworks/R.framework"
  magpie_say "  (packages installed with that R go away too; your course folders are untouched)"
  magpie_say "  (that Rscript: $(command -v Rscript 2>/dev/null))"
}

# R's own Fortran compiler, printed only when it really is executable;
# empty otherwise. Ask R, never guess the path: `R CMD config FC` reports
# the compiler R was configured with (plus -arch flags after it), so it is
# the only probe that can tell a usable compiler from a folder that merely
# exists. Absolute FC entries are access-checked directly, bare ones
# (e.g. plain "gfortran") go through Sys.which first. Never fails the
# caller: an R without a Fortran, a broken FC string or a failing Rscript
# all come back empty.
magpie_r_fc() {
  fc=$(Rscript --vanilla -e 'fc <- suppressWarnings(system("R CMD config FC 2>/dev/null", intern = TRUE))
w <- scan(text = paste(fc, collapse = " "), what = "", quiet = TRUE)
if (!length(w)) quit(status = 1)
p <- w[1]
if (!grepl("/", p)) { s <- Sys.which(p); if (!nzchar(s[1])) quit(status = 1); p <- s[1] }
if (file.access(p, 1) == 0) cat(p)' 2>/dev/null) || fc=""
  printf '%s\n' "$fc"
}

# Is a usable gfortran there? With R installed, R's own FC is the only
# test that matters (a PATH-provided gfortran is covered: FC then resolves
# through Sys.which). Without R (this step runs BEFORE magpie_step_r on a
# fresh machine) fall back to the plain probes: PATH, then the modern pkg
# target, then the legacy 6.x-era tree. The 2026-11 loop was exactly this
# probe missing /opt: the 14.2 pkg installed fine, the check looked at
# /usr/local and reinstalled it until the step failed.
magpie_have_gfortran() {
  if command -v Rscript >/dev/null 2>&1; then
    if [ -n "$(magpie_r_fc)" ]; then
      return 0
    fi
    return 1
  fi
  command -v gfortran >/dev/null 2>&1 \
    || [ -x "$MAGPIE_GFORTRAN_DIR_NEW/bin/gfortran" ] \
    || [ -x "$MAGPIE_GFORTRAN_DIR/bin/gfortran" ]
}

# gfortran is usually NOT on PATH: register the bin dir holding it for
# this run + the rc, or renv compiles and the sandboxed children
# never find a Fortran compiler. R's FC dir wins when FC resolved; else
# the dir the fallback probe actually found a gfortran in (modern pkg
# target first, legacy tree next), so the registered dir is never one
# that holds nothing. Reached only when magpie_have_gfortran was true.
magpie_register_gfortran() {
  if command -v gfortran >/dev/null 2>&1; then
    return 0
  fi
  gdir=${MAGPIE_PKG_GDIR:-$MAGPIE_GFORTRAN_DIR_NEW}
  fc=$(magpie_r_fc)
  if [ -n "$fc" ]; then
    bin=$(dirname "$fc")
  elif [ -x "$gdir/bin/gfortran" ]; then
    bin="$gdir/bin"
  elif [ -x "$MAGPIE_GFORTRAN_DIR/bin/gfortran" ]; then
    bin="$MAGPIE_GFORTRAN_DIR/bin"
  else
    bin="$gdir/bin"
  fi
  if magpie_rc_add_path "$MAGPIE_RC" "$bin"; then
    magpie_log "gfortran registered in $MAGPIE_RC + this run"
  fi
}

# The -dev library list for R package compilation. Ubuntu 26.04+
# marks the libcurl4-*-dev flavours as conflicting - request the
# openssl one only (renv builds the R curl/httr stack against it).
magpie_apt_tools_install() {
  sudo apt-get -o DPkg::Lock::Timeout=120 install -y -o Acquire::Retries=3 \
    git wget zip unzip r-base pandoc build-essential cmake gfortran \
    gdal-bin libcurl4-openssl-dev \
    libfontconfig1 libfontconfig1-dev libfreetype-dev libfribidi-dev \
    libgdal-dev libgit2-dev libglpk-dev libharfbuzz-dev libjpeg-dev \
    libnetcdf-dev libpng-dev libpoppler-cpp-dev libcairo2-dev libssl-dev \
    libtiff5-dev libudunits2-dev libxml2-dev libuv1-dev pari-gp qpdf
}

# Ubuntu ships an R too old for magpie before 24.04 (22.04: 4.1.x) -
# say so up front instead of failing at the checks much later. The hint
# points blocked users at the current LTS, 26.04 (course-tested).
magpie_ubuntu_floor() {
  rel="${MAGPIE_OS_RELEASE:-/etc/os-release}"
  id=$(sed -n 's/^ID=//p' "$rel" 2>/dev/null | tr -d '"')
  ver=$(sed -n 's/^VERSION_ID=//p' "$rel" 2>/dev/null | tr -d '"')
  major=${ver%%.*}
  [ "$id" = "ubuntu" ] || return 0
  case $major in
    ""|*[!0-9]*) return 0 ;;
  esac
  if [ "$major" -lt 24 ]; then
    magpie_fail "Ubuntu $ver ships an R older than 4.3 - use Ubuntu 24.04+ (in WSL: wsl --install -d Ubuntu-26.04)"
  fi
}

# Representative subset of the -dev/build package list below: an old
# install that predates them must not skip the apt step (renv compile
# of sf/terra would fail later). dpkg -s is also true for known-but-
# broken packages, so require the "install ok installed" status line.
magpie_apt_have_devlibs() {
  for pkg in build-essential cmake gfortran libudunits2-dev libgdal-dev \
    libcurl4-openssl-dev libgit2-dev libglpk-dev libxml2-dev; do
    status=$(dpkg -s "$pkg" 2>/dev/null) || return 1
    case $status in
      *"Status: install ok installed"*) ;;
      *) return 1 ;;
    esac
  done
  return 0
}

# Linux: base tools + the -dev libraries R packages compile against,
# one apt call. Skip when R, pandoc AND the build libraries are all
# there. A failed install often means a stale image: runtime libs
# older than the -dev candidates. One dist-upgrade, then retry the
# same install.
magpie_apt_tools_body() {
  magpie_sudo_warm || return 1
  sudo apt-get -o DPkg::Lock::Timeout=120 update || return 1
  if ! magpie_apt_tools_install; then
    magpie_log "bulk install failed - retrying after dist-upgrade"
    sudo apt-get -o DPkg::Lock::Timeout=120 dist-upgrade -y \
      -o Acquire::Retries=3 || return 1
    magpie_apt_tools_install || return 1
  fi
  # Pandoc AND a new-enough R: an apt r-base older than 4.3 must not
  # read as success here (it would only fail at the checks later).
  command -v pandoc >/dev/null 2>&1 && magpie_have_r
}

magpie_step_apt_tools() {
  magpie_ubuntu_floor
  if magpie_have_r && command -v pandoc >/dev/null 2>&1 \
    && magpie_apt_have_devlibs; then
    magpie_log "R + pandoc + build libraries present - apt tools step skipped"
    return 0
  fi
  magpie_say_progress "R, pandoc + support packages" "5-15 min, just wait"
  if ! magpie_retry 3 magpie_apt_tools_body; then
    magpie_step_failed "apt course tools"
  fi
  magpie_say "OK: R + support packages installed"
}

# macOS: three pinned .pkg steps, each skip-if-done. No Homebrew.
magpie_step_gfortran() {
  # This run's pkg target: what the pinned pkg installs into and what
  # magpie_register_gfortran falls back to when R has no FC to ask.
  MAGPIE_PKG_GDIR=$MAGPIE_GFORTRAN_DIR_NEW
  MAGPIE_PKG_URL=$GFORTRAN_URL
  MAGPIE_PKG_SHA=$GFORTRAN_SHA256
  if magpie_have_gfortran; then
    magpie_log "gfortran: present"
    magpie_register_gfortran
    return 0
  fi
  magpie_say_progress "gfortran $GFORTRAN_VERSION" "about 2-5 min"
  if ! magpie_retry 3 magpie_gfortran_body; then
    magpie_step_failed "gfortran install"
  fi
  magpie_register_gfortran
  magpie_say "OK: gfortran installed"
}

magpie_gfortran_body() {
  # ${...:-} so a standalone body call (harness, reruns) stays sane
  # under set -u when the step did not set the target.
  magpie_log "gfortran install attempt: gfortran-$GFORTRAN_VERSION-universal.pkg, FC target ${MAGPIE_PKG_GDIR:-$MAGPIE_GFORTRAN_DIR_NEW}/bin"
  magpie_install_pkg gfortran "$MAGPIE_PKG_URL" "$MAGPIE_PKG_SHA" || return 1
  if magpie_have_gfortran; then
    return 0
  fi
  # The installer reported success and R still has no usable Fortran
  # compiler: one line of real state (what FC resolves to + what the two
  # pkg targets actually hold) belongs in the log, or the feed's 25-line
  # tail shows nothing but repeated identical `installer:` stanzas - that
  # is how the 2026-11 loop stayed unreadable. Listing failures never
  # change the verdict: the pipelines end in tr, and 1 is returned here.
  # shellcheck disable=SC2012  # one-line listing for a log line, not parsing.
  ls_new=$(ls "$MAGPIE_GFORTRAN_DIR_NEW/bin" 2>/dev/null | tr '\n' ' ')
  # shellcheck disable=SC2012
  ls_old=$(ls "$MAGPIE_GFORTRAN_DIR/bin" 2>/dev/null | tr '\n' ' ')
  magpie_log "gfortran pkg installed, no usable FC: fc=$(magpie_r_fc) | new $MAGPIE_GFORTRAN_DIR_NEW/bin: ($ls_new) | legacy $MAGPIE_GFORTRAN_DIR/bin: ($ls_old)"
  return 1
}

magpie_step_r() {
  if magpie_have_r; then
    magpie_log "R: present (>= 4.3)"
    return 0
  fi
  case $(uname -m) in
    arm64) MAGPIE_PKG_URL=$R_URL_DARWIN_ARM64; MAGPIE_PKG_SHA=$R_SHA256_DARWIN_ARM64 ;;
    *) MAGPIE_PKG_URL=$R_URL_DARWIN_X64; MAGPIE_PKG_SHA=$R_SHA256_DARWIN_X64 ;;
  esac
  magpie_say_progress "R $R_VERSION" "about 2-5 min"
  if ! magpie_retry 3 magpie_r_body; then
    magpie_step_failed "R install"
  fi
  magpie_say "OK: R installed"
}

magpie_r_body() {
  magpie_install_pkg R "$MAGPIE_PKG_URL" "$MAGPIE_PKG_SHA" || return 1
  magpie_have_r
}

magpie_step_pandoc() {
  if command -v pandoc >/dev/null 2>&1; then
    magpie_log "pandoc: present"
    return 0
  fi
  case $(uname -m) in
    arm64) MAGPIE_PKG_URL=$PANDOC_URL_DARWIN_ARM64; MAGPIE_PKG_SHA=$PANDOC_SHA256_DARWIN_ARM64 ;;
    *) MAGPIE_PKG_URL=$PANDOC_URL_DARWIN_X64; MAGPIE_PKG_SHA=$PANDOC_SHA256_DARWIN_X64 ;;
  esac
  magpie_say_progress "pandoc $PANDOC_VERSION" "about 1-2 min"
  if ! magpie_retry 3 magpie_pandoc_body; then
    magpie_step_failed "pandoc install"
  fi
  magpie_say "OK: pandoc installed"
}

magpie_pandoc_body() {
  magpie_install_pkg pandoc "$MAGPIE_PKG_URL" "$MAGPIE_PKG_SHA" || return 1
  command -v pandoc >/dev/null 2>&1
}

# macOS: seed R's own external-library home (/opt/R/<arch>, named on
# the CRAN macOS page; R's package builds search it with -I/-L, measured
# on CI) with libjpeg + libpng. CRAN mac binaries can lag the source
# tree, and the lagged jpeg/ggiraph source builds die on headers the
# CLT does not ship (I18, 6.10). Autotools only - no cmake: students
# hold just the CLT, and CI measured that a cmake-built libjpeg-turbo
# links with an @rpath install name that package loads then refuse
# (dlopen), while these autotools builds carry absolute install names.
magpie_r_libs_prefix() {
  if [ -n "${MAGPIE_R_LIBS_PREFIX:-}" ]; then
    printf '%s' "$MAGPIE_R_LIBS_PREFIX"
  elif [ "$(uname -m)" = "arm64" ]; then
    printf '/opt/R/arm64'
  else
    printf '/opt/R/x86_64'
  fi
}

magpie_step_r_libs() {
  prefix=$(magpie_r_libs_prefix)
  if [ -f "$prefix/include/jpeglib.h" ] && [ -f "$prefix/include/png.h" ]; then
    magpie_log "R build libraries: present ($prefix)"
    return 0
  fi
  magpie_say_progress "R build libraries" "about 1-3 min"
  if ! magpie_retry 3 magpie_r_libs_body; then
    magpie_step_failed "R build libraries"
  fi
  magpie_say "OK: R build libraries ready"
}

magpie_r_libs_body() {
  prefix=$(magpie_r_libs_prefix)
  tmp="$MAGPIE_SETUP_DIR/setup-rlibs"
  mkdir -p "$tmp" || return 1
  magpie_download "$JPEGSRC_URL" "$tmp/jpegsrc.tar.gz" "$JPEGSRC_SHA256" || return 1
  magpie_download "$LIBPNG_URL" "$tmp/libpng.tar.gz" "$LIBPNG_SHA256" || return 1
  tar -xzf "$tmp/jpegsrc.tar.gz" -C "$tmp" || return 1
  tar -xzf "$tmp/libpng.tar.gz" -C "$tmp" || return 1
  # A failed build stays retryable: the temp tree survives for the next
  # attempt (magpie_download re-verifies the tarballs, extraction rewrites).
  ( cd "$tmp/jpeg-$JPEGSRC_VERSION" \
    && ./configure --prefix="$prefix" --enable-shared >/dev/null \
    && make -j2 >/dev/null \
    && sudo make install >/dev/null ) || return 1
  ( cd "$tmp/libpng-$LIBPNG_VERSION" \
    && ./configure --prefix="$prefix" >/dev/null \
    && make -j2 >/dev/null \
    && sudo make install >/dev/null ) || return 1
  sudo chmod -R a+rX "$prefix" || return 1
  rm -rf "$tmp"
  [ -f "$prefix/include/jpeglib.h" ] && [ -f "$prefix/include/png.h" ]
}

magpie_step_course_tools() {
  if [ "$MAGPIE_OS" = "linux" ]; then
    magpie_step_apt_tools
    return 0
  fi
  magpie_step_gfortran
  magpie_step_r
  magpie_step_r_libs
  magpie_step_pandoc
}

# ---------------- TinyTeX + tex PATH ----------------

magpie_tinytex_body() {
  # 2026-11 course machines carried a tinytex so old it still fetched
  # yihui.org/tinytex/TinyTeX-1.tgz - a 404 since the prebuilt releases
  # moved to GitHub. Refresh tinytex in its default library FIRST (the
  # user library is first in .libPaths() and shadows any ancient
  # framework copy), and never silence the installer: the swallowed
  # output is what hid the failed update from the feed. The version gate
  # has to live in its own Rscript call - Rscript exits 0 even when
  # install.packages fails - and a pre-0.46 tinytex would run the dead
  # downloader and abort the body anyway.
  Rscript -e 'install.packages("tinytex", repos = "https://cloud.r-project.org")'
  Rscript -e 'if (packageVersion("tinytex") < "0.46") quit(status = 1)
    tinytex::install_tinytex()'
}

magpie_step_tinytex() {
  # Skip only when a working tex exists (PATH or complete TinyTeX
  # folder): a dir from a killed run must NOT block the reinstall
  # forever. Empty output, not exit status: an empty glob loop
  # returns 0.
  if [ -n "$(magpie_texbin)" ]; then
    magpie_log "TinyTeX: already installed"
  else
    # No usable tex anywhere: any TinyTeX root that exists is an
    # incomplete leftover of a killed run - clear both install spots.
    for root in "$HOME/Library/TinyTeX" "$HOME/.TinyTeX"; do
      if [ -d "$root" ]; then
        magpie_log "TinyTeX: incomplete folder found - reinstalling"
        rm -rf "$root"
      fi
    done
    magpie_say_progress "TinyTeX" "a few minutes"
    if ! magpie_retry 3 magpie_tinytex_body; then
      # I20: an R below the pin makes the 404 deterministic, so this
      # failure IS the old-R verdict - pass 1 hands over under its name
      # and pass 2 honestly reads "(twice, reproducible)".
      MAGPIE_R_OLD_LINE=$(magpie_r_old_line)
      if [ "${MAGPIE_PASS:-1}" = "2" ]; then
        magpie_say_old_r_howto
      fi
      magpie_step_failed "${MAGPIE_R_OLD_LINE:-TinyTeX install}"
    fi
    magpie_say "OK: TinyTeX installed"
  fi
  magpie_register_tex
}

# The tex directory: from PATH, else a TinyTeX bin holding tex.
# tinytex::install_tinytex() uses ~/Library/TinyTeX on macOS and
# ~/.TinyTeX on Linux - both roots are searched on every OS.
magpie_texbin() {
  texbin=$(dirname "$(command -v tex 2>/dev/null || echo /nonexistent)")
  if [ -x "$texbin/tex" ]; then
    printf '%s\n' "$texbin"
    return 0
  fi
  for root in "$HOME/Library/TinyTeX" "$HOME/.TinyTeX"; do
    for d in "$root"/bin/*/; do
      if [ -x "${d}tex" ]; then
        printf '%s\n' "${d%/}"
        return 0
      fi
    done
  done
}

# The tinytex installer only edits rc files - register the dir for
# this run too, or every fresh run shows a false FAIL tex.
magpie_register_tex() {
  texbin=$(magpie_texbin)
  if [ -z "$texbin" ]; then
    return 0
  fi
  if magpie_rc_add_path "$MAGPIE_RC" "$texbin"; then
    magpie_log "TinyTeX registered in $MAGPIE_RC + this run"
  fi
}

# ---------------- GAMS ----------------

magpie_find_gams_dir() {
  # The pinned version's folder first: with several installs, never
  # hand out (or delete) a version this script did not choose.
  d="$HOME/gams/gams${GAMS_VERSION}_linux_x64_64_sfx"
  if [ -d "$d" ]; then
    printf '%s\n' "$d"
    return 0
  fi
  for d in "$HOME"/gams/gams*_linux_x64_64_sfx; do
    if [ -d "$d" ]; then
      printf '%s\n' "$d"
      return 0
    fi
  done
  return 1
}

# The GAMS system folder: home of the RESOLVED gams binary, where
# GAMS reads gamslice.txt. Resolution is magpie_find_gams itself
# (PATH first, symlink followed on EITHER OS) so the probe, the licence
# write and the sandbox run-path never see different binaries.
# Without a resolvable binary: the ~/gams install folder (Linux) or
# the pkg framework folder (macOS).
magpie_gams_sysdir() {
  gbin=$(magpie_find_gams) && {
    printf '%s\n' "$(dirname "$gbin")"
    return 0
  }
  if [ "$MAGPIE_OS" != "linux" ]; then
    if [ -d "$MAGPIE_GAMS_FRAMEWORK_DIR" ]; then
      printf '%s\n' "$MAGPIE_GAMS_FRAMEWORK_DIR"
      return 0
    fi
    return 1
  fi
  magpie_find_gams_dir
}

# Absolute, symlink-free path of $1. macOS has no readlink -f before
# 12.3, so follow the links one by one (a relative target resolves
# against the link's own folder) and take the parent's physical folder.
magpie_realpath() {
  rp=$1
  hops=0
  while [ -L "$rp" ]; do
    hops=$((hops + 1))
    if [ "$hops" -gt 20 ]; then
      return 1
    fi
    tgt=$(readlink "$rp") || return 1
    case $tgt in
      /*) rp=$tgt ;;
      *) rp=$(dirname "$rp")/$tgt ;;
    esac
  done
  rdir=$(dirname "$rp")
  case $rdir in
    /*) ;;
    *) rdir=$PWD/$rdir ;;
  esac
  phys=$(cd -P "$rdir" 2>/dev/null && pwd -P) || return 1
  printf '%s\n' "$phys/$(basename "$rp")"
}

magpie_find_gams() {
  if command -v gams >/dev/null 2>&1; then
    gpath=$(command -v gams)
    # A symlinked gams must map to its real binary on EITHER OS: the
    # folder it truly lives in is where GAMS reads its gamslice (and
    # what the sandbox profile has to grant).
    real=$(magpie_realpath "$gpath") && [ -n "$real" ] && gpath="$real"
    printf '%s\n' "$gpath"
    return 0
  fi
  if [ "$MAGPIE_OS" = "linux" ]; then
    d=$(magpie_find_gams_dir) || return 1
    if [ -x "$d/gams" ]; then
      printf '%s\n' "$d/gams"
      return 0
    fi
    return 1
  fi
  if [ -x "$MAGPIE_GAMS_FRAMEWORK_DIR/gams" ]; then
    printf '%s\n' "$MAGPIE_GAMS_FRAMEWORK_DIR/gams"
    return 0
  fi
  return 1
}

# The gams banner as the RESOLVED binary sees it. One shared probe,
# one binary, for the licence step and the check ladder. GAMS writes
# into its work folder: run only inside a scratch dir (removed),
# never where the script happens to stand.
# Exit codes: 0 banner on stdout (may be empty); 1 no gams binary;
# 2 no scratch dir.
magpie_probe_gams_banner() {
  gbin=$(magpie_find_gams) || return 1
  gtmp=$(mktemp -d 2>/dev/null) || return 2
  gout=""
  # shellcheck disable=SC2015  # any failure must still yield output, not abort.
  gout=$( cd "$gtmp" && "$gbin" 2>&1 || true )
  rm -rf "$gtmp"
  printf '%s\n' "$gout"
}

# Linux: run the pinned self-extractor inside ~/gams. The checksum is
# re-checked right before the exe runs. No gamsinst (magpie names its
# solvers itself, like the official MAgPIE Dockerfile).
magpie_gams_body_linux() {
  dl="$MAGPIE_SETUP_DIR/setup-dl-gams.exe"
  magpie_download "$GAMS_URL_LINUX_X64" "$dl" "$GAMS_SHA256_LINUX_X64" || return 1
  if [ "$(magpie_sha256 "$dl")" != "$GAMS_SHA256_LINUX_X64" ]; then
    magpie_log "checksum re-check failed before extract: $dl"
    rm -f "$dl"
    return 1
  fi
  mkdir -p "$HOME/gams" || return 1
  # Remove this version's folder only (what the extractor recreates) -
  # never another version that might still work.
  rm -rf "$HOME/gams/gams${GAMS_VERSION}_linux_x64_64_sfx"
  if ! ( cd "$HOME/gams" && chmod +x "$dl" && "$dl" >/dev/null 2>&1 ); then
    magpie_log "GAMS self-extractor failed"
    return 1
  fi
  magpie_find_gams_dir >/dev/null || return 1
  rm -f "$dl"
}

magpie_gams_body_macos() {
  magpie_install_pkg gams "$MAGPIE_PKG_URL" "$MAGPIE_PKG_SHA" || return 1
  magpie_find_gams >/dev/null
}

magpie_gams_body() {
  if [ "$MAGPIE_OS" = "linux" ]; then
    magpie_gams_body_linux
  else
    magpie_gams_body_macos
  fi
}

magpie_install_gams() {
  if magpie_find_gams >/dev/null; then
    magpie_log "GAMS: already installed"
    return 0
  fi
  if [ "$MAGPIE_OS" = "linux" ] && [ "$(uname -m)" != "x86_64" ]; then
    magpie_fail "GAMS download supports x86_64 (WSL) only - tell the TA"
  fi
  if [ "$MAGPIE_OS" != "linux" ]; then
    case $(uname -m) in
      arm64) MAGPIE_PKG_URL=$GAMS_URL_DARWIN_ARM64; MAGPIE_PKG_SHA=$GAMS_SHA256_DARWIN_ARM64 ;;
      *) MAGPIE_PKG_URL=$GAMS_URL_DARWIN_X64; MAGPIE_PKG_SHA=$GAMS_SHA256_DARWIN_X64 ;;
    esac
  fi
  magpie_say_progress "GAMS $GAMS_VERSION" "about 3-10 min (~500-670 MB download)"
  if ! magpie_retry 3 magpie_gams_body; then
    magpie_step_failed "GAMS install"
  fi
  magpie_say "OK: GAMS $GAMS_VERSION installed"
  magpie_report "setup: gams $GAMS_VERSION installed"
}

magpie_register_gams() {
  if [ "$MAGPIE_OS" = "linux" ]; then
    dir=$(magpie_find_gams_dir) || return 0
    if magpie_rc_add_path "$MAGPIE_RC" "$dir"; then
      magpie_log "GAMS registered in $MAGPIE_RC + this run"
    fi
    return 0
  fi
  if ! command -v gams >/dev/null 2>&1 \
    && [ -d "$MAGPIE_GAMS_FRAMEWORK_DIR" ] \
    && magpie_rc_add_path "$MAGPIE_RC" "$MAGPIE_GAMS_FRAMEWORK_DIR"; then
    magpie_log "GAMS registered in $MAGPIE_RC"
  fi
}

# ---------------- licence ----------------

# Where the course gamslice gets written - the folder GAMS reads:
# Linux: the resolved system folder. macOS: the framework folder
# while it holds a gamslice.txt (such a gamslice outranks the user data
# dir - unverified on a real Mac, the post-write probe is the safety
# net), else the user data dir (a plain pkg install has no gamslice).
magpie_licence_dir() {
  if [ "$MAGPIE_OS" = "darwin" ]; then
    if [ -f "$MAGPIE_GAMS_FRAMEWORK_DIR/gamslice.txt" ]; then
      printf '%s\n' "$MAGPIE_GAMS_FRAMEWORK_DIR"
      return 0
    fi
    printf '%s\n' "$HOME/Library/Application Support/GAMS"
    return 0
  fi
  magpie_gams_sysdir
}

# True when the teacher pasted real licence text into this script
# (silent - safe to call from the checks). A blank heredoc counts as
# NOT embedded: deleting the placeholder line without pasting anything
# must not write an empty licence file.
magpie_licence_embedded() {
  marker="__PASTE_CONTENTS_OF_gamslice.txt_HERE__"
  body=$(magpie_licence_text) || return 1
  case $body in
    *"$marker"*) return 1 ;;
  esac
  [ -n "$(printf '%s' "$body" | tr -d '[:space:]')" ]
}

# Warn once per run (setup_path checks early, install_licence later;
# the duplicate warning would hit the feed twice).
magpie_licence_available() {
  if [ -n "${MAGPIE_LIC_MISSING+x}" ]; then
    return "$MAGPIE_LIC_MISSING"
  fi
  if magpie_licence_embedded; then
    MAGPIE_LIC_MISSING=0
    return 0
  fi
  MAGPIE_LIC_MISSING=1
  magpie_say "WARNING: the course licence was not embedded in this script."
  magpie_say "Tell the TA - they will paste it into the script."
  magpie_report "setup: WARNING gamslice not embedded"
  return 1
}

magpie_install_licence() {
  dir=$(magpie_licence_dir) || dir=""
  if [ -z "$dir" ]; then
    magpie_say "GAMS folder is missing - the licence needs a rerun of this file."
    magpie_report "setup: WARNING licence not written, no gams folder"
    return 1
  fi
  target="$dir/gamslice.txt"
  # Ask the RESOLVED binary (the one the checks run) which licence GAMS
  # actually reads: its banner is the ground truth for WHAT IS INSTALLED,
  # the embedded gamslice for WHAT WE WANT. No binary to ask: fall back
  # to comparing the file itself (an installed but not yet runnable GAMS).
  gout=$(magpie_probe_gams_banner)
  gprobe=$?
  if [ "$gprobe" = 2 ]; then
    magpie_say "GAMS licence probe needs a temp folder - free space in /tmp and rerun this file."
    magpie_report "setup: WARNING licence probe needs a temp folder"
    return 1
  fi
  # Classify that banner ONCE, demo/expired FIRST: the real demo banner
  # itself reads "Licensee: GAMS Demo ..." plus "The installed license
  # is valid.", so neither phrase may outrank it. Here that is STRICTER
  # than the check ladder, which ranks the course licensee name above a
  # demo word: this step decides provenance of a file it may rewrite, so
  # a banner that mentions demo or expiry is never trusted.
  lic_state=unknown
  if [ "$gprobe" = 1 ]; then
    lic_state=noprobe
  elif printf '%s\n' "$gout" | grep -qiE "demo|expired"; then
    lic_state=bad
  elif [ -n "$MAGPIE_COURSE_LICENSEE" ] \
    && printf '%s\n' "$gout" | grep -qiF "$MAGPIE_COURSE_LICENSEE"; then
    lic_state=course
  elif printf '%s\n' "$gout" | grep -qiE "license is valid|licensee"; then
    lic_state=foreign
  fi
  # A banner that already reports a working licence: the reason to keep
  # the file as it is, decided once and logged on every path that does.
  lic_keep=""
  case $lic_state in
    course)
      lic_keep="course licence: already in place (banner shows the course licensee)"
      ;;
    foreign)
      # Replacing a foreign VALID gamslice could break a working install.
      # Trade-off: a foreign gamslice missing magpie's solvers only shows
      # mid-run - the full run is the check then.
      lic_keep="keeping the foreign valid gamslice (banner lacks the course licensee)"
      ;;
  esac
  if ! magpie_licence_embedded; then
    # Nothing to write: a licence that works stays as it is.
    if [ -n "$lic_keep" ]; then
      magpie_log "$lic_keep"
      return 0
    fi
    # Demo/expired/missing banner and no licence to write: warn + feed.
    magpie_licence_available
    return 1
  fi
  tmp=$(mktemp) || return 1
  # The licence text is sensitive before it reaches its target folder.
  chmod 600 "$tmp"
  magpie_licence_text > "$tmp"
  # With the gamslice embedded, THAT text is authoritative: a file that
  # already matches it byte for byte is never rewritten - whatever the
  # banner said. No .bak clobber, no false replacement post, no sudo
  # prompt per run.
  if [ -f "$target" ] && cmp -s "$tmp" "$target"; then
    rm -f "$tmp"
    if [ "$lic_state" = unknown ]; then
      magpie_log "course gamslice in place but gams banner unreadable"
    fi
    magpie_log "course licence: already in place"
    return 0
  fi
  if [ -n "$lic_keep" ]; then
    magpie_log "$lic_keep"
    rm -f "$tmp"
    return 0
  fi
  # Demo/expired (bad), unreadable banner (unknown) or no binary to ask
  # (noprobe): the course gamslice goes in. An expired course licence is
  # bad too, so it is replaced here as well.
  # A DIFFERENT gamslice sits there - usually the demo licence the GAMS
  # installer ships. Existence alone must never skip the course
  # licence (that kept the 2026-11 machine on the demo forever); the
  # course gamslice replaces it, the old copy survives as .bak.
  replacing=""
  if [ -f "$target" ]; then
    replacing=1
  fi
  if [ -e "$dir" ] && [ ! -w "$dir" ]; then
    # Root-owned sysdir (e.g. /opt GAMS, the macOS framework): the
    # sudo path - credentials are warm while this step runs (before
    # magpie_stop_keepalive). The student owns the file afterwards.
    if [ -n "$replacing" ] && ! sudo cp "$target" "$target.bak"; then
      rm -f "$tmp"
      magpie_say "GAMS folder $dir is not writable even with sudo - tell the TA."
      magpie_report "setup: FAIL licence dir not writable"
      return 1
    fi
    # SC2024: both redirects run as the caller - reading our own tmp
    # file and /dev/null is exactly what is wanted here.
    # shellcheck disable=SC2024
    if ! sudo tee "$target" < "$tmp" > /dev/null; then
      rm -f "$tmp"
      magpie_say "GAMS folder $dir is not writable even with sudo - tell the TA."
      magpie_report "setup: FAIL licence dir not writable"
      return 1
    fi
    sudo chown "$USER" "$target" || magpie_log "could not chown $target to $USER"
    chmod 600 "$target" || magpie_log "could not set mode 600 on $target"
    # sudo tee copies instead of moving: the licence copy in TMPDIR is
    # ours to remove.
    rm -f "$tmp"
  else
    mkdir -p "$dir" || { rm -f "$tmp"; return 1; }
    # The private mode fits student-owned folders only - never a
    # system folder like the macOS framework dir.
    if [ "$MAGPIE_OS" = "darwin" ]; then
      case $dir in
        "$HOME"|"$HOME"/*) chmod 700 "$dir" ;;
      esac
    fi
    if [ -n "$replacing" ]; then
      cp "$target" "$target.bak" 2>/dev/null || true
    fi
    mv "$tmp" "$target" || return 1
    chmod 600 "$target"
  fi
  if [ -n "$replacing" ]; then
    magpie_log "replacing non-course gamslice.txt (old copy kept as $target.bak)"
    magpie_report "setup: replaced non-course gamslice.txt"
  fi
  magpie_log "course licence written to $target"
  # Post-write verify (I10/I12 hardening): probe the same binary
  # again. A botched teacher fill-in, a wrong-target write or a licence
  # that is already expired lands here honestly instead of masquerading
  # as "licence missing" in the checks below. demo/expired outranks the
  # course licensee name here too (stricter than check 8, on purpose).
  if [ "$gprobe" = 0 ]; then
    verify_bad=""
    if ! vout=$(magpie_probe_gams_banner); then
      magpie_log "gamslice written but the verify probe needs gams and a scratch dir"
      return 0
    fi
    if printf '%s\n' "$vout" | grep -qiE "demo|expired"; then
      verify_bad="banner reports a demo or expired licence"
    elif [ -n "$MAGPIE_COURSE_LICENSEE" ] \
      && ! printf '%s\n' "$vout" | grep -qiF "$MAGPIE_COURSE_LICENSEE"; then
      verify_bad="banner lacks the course licensee"
    fi
    if [ -n "$verify_bad" ]; then
      magpie_log "gams rejected the written gamslice: $verify_bad"
      magpie_say "FAIL: course gamslice rejected by gams - tell the TA."
      magpie_report "setup: FAIL course gamslice rejected by gams - tell the TA"
      return 1
    fi
    magpie_log "course licence confirmed in the gams banner"
  fi
}

# ---------------- nono profile ----------------

magpie_nono_pack_version() {
  sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' \
    "$HOME/.config/nono/packages/nolabs-ai/opencode/package.json" 2>/dev/null \
    | head -n 1
}

# Pull the pinned pack version. The installed package.json must then
# report exactly the pin.
magpie_nono_pull() {
  ref="nolabs-ai/opencode@$NONO_PACK_VERSION"
  if [ -n "${MAGPIE_PACK_FORCE:-}" ]; then
    nono pull --force "$ref" || return 1
  else
    nono pull "$ref" || return 1
  fi
  if [ "$(magpie_nono_pack_version)" != "$NONO_PACK_VERSION" ]; then
    magpie_log "nono pack wrong version after pull: got $(magpie_nono_pack_version), want $NONO_PACK_VERSION"
    return 1
  fi
  return 0
}

# The pack defines the sandbox, so the version is pinned like the
# binaries: same pull on every machine, no silent registry drift.
magpie_pull_nono_profile() {
  marker="$HOME/.config/nono/packages/nolabs-ai/opencode/package.json"
  MAGPIE_PACK_FORCE=""
  if [ -f "$marker" ]; then
    if [ "$(magpie_nono_pack_version)" = "$NONO_PACK_VERSION" ]; then
      magpie_log "nono profile opencode: already pulled"
      return 0
    fi
    magpie_log "nono pack version drift: got $(magpie_nono_pack_version), want $NONO_PACK_VERSION"
    MAGPIE_PACK_FORCE=1
  fi
  magpie_say_progress "course sandbox settings" "about 1 min"
  if ! magpie_retry 3 magpie_nono_pull; then
    magpie_step_failed "nono profile pull"
  fi
  # Pin keeps the pack out of `nono update`: the sandbox policy stays
  # exactly as pinned until this script raises the pin. Best effort.
  nono pin nolabs-ai/opencode >/dev/null 2>&1 \
    || magpie_log "nono pack pin failed - updates not blocked, tell the TA"
  magpie_log "nono profile opencode pulled ($NONO_PACK_VERSION)"
  magpie_report "setup: nono profile pulled"
}

# Course profile on top of the pinned opencode pack: read-list for
# GAMS, R, gfortran, TinyTeX and the licence folder; write-list for the
# madrat mainfolder (cache for any madrat reads) and the renv cache
# folder (run-folder renv restores through it).
# Optional read folders go in only when they exist: the validator
# rejects a policy path missing on disk, and several are optional -
# ~/.TinyTeX stays missing when apt provided tex, the macOS licence
# folder when no licence is embedded, the macOS pkg framework/gfortran
# folders when a tool was installed another way. The two cache folders
# are created by magpie_register_caches before this step, so they stay
# literal lines (the write list must not depend on folder luck).
# Collect the read list: keep a candidate only when it exists and no
# earlier entry already covers it (exact path, or an earlier entry is
# its parent - e.g. R.home() covers the base library below it).
magpie_add_read_dir() {
  d=$1
  if [ -z "$d" ] || [ ! -d "$d" ]; then
    return 0
  fi
  # shellcheck disable=SC2154  # MAGPIE_READ_DIRS is built by the caller.
  # Own save name, never the shared oldIFS: this helper runs inside the
  # builder's newline-IFS loops, and overwriting the outer save made the
  # builder restore '\n' for the whole run (mac-bench r1's gate killer).
  add_oldIFS=$IFS
  IFS='
'
  for e in $MAGPIE_READ_DIRS; do
    if [ "$d" = "$e" ] || [ "${d#"$e"/}" != "$d" ]; then
      IFS=$add_oldIFS
      return 0
    fi
  done
  IFS=$add_oldIFS
  MAGPIE_READ_DIRS="$MAGPIE_READ_DIRS$d
"
}

magpie_build_nono_profile() {
  dir="$HOME/.config/nono/profiles"
  f="$dir/magpie-profile.json"
  mkdir -p "$dir" || return 1
  tmp=$(mktemp) || return 1
  MAGPIE_READ_DIRS=""
  if [ "$MAGPIE_OS" = "darwin" ]; then
    magpie_add_read_dir "/Library/Frameworks/R.framework"
    magpie_add_read_dir "$MAGPIE_GFORTRAN_DIR_NEW"
    magpie_add_read_dir "$MAGPIE_GFORTRAN_DIR"
    magpie_add_read_dir "$HOME/Library/TinyTeX"
    magpie_add_read_dir "$HOME/.TinyTeX"
    magpie_add_read_dir "$HOME/Library/Application Support/GAMS"
    # A GAMS resolved OUTSIDE the pkg framework: its folder - holding
    # the gamslice the licence step may write - must be readable in the
    # sandbox too, INCLUDING under $HOME (a ~/Applications install is a
    # sub-tree grant, like the TinyTeX trees above; only $HOME itself
    # stays ungranted). $gfw - the framework root, derived here from
    # MAGPIE_GAMS_FRAMEWORK_DIR (a hard-coded second copy of the default
    # path went stale for any other layout) - is the read_extra entry and
    # covers the framework's own Resources; the data dir dedupes against
    # its entry.
    gfw=${MAGPIE_GAMS_FRAMEWORK_DIR%%/GAMS.framework/*}/GAMS.framework
    gd=$(magpie_gams_sysdir 2>/dev/null) || gd=""
    case $gd in
      ""|"$MAGPIE_GAMS_FRAMEWORK_DIR"|"$MAGPIE_GAMS_FRAMEWORK_DIR"/*|\
        "$gfw"|"$gfw"/*|"$HOME") gd="" ;;
    esac
    magpie_add_read_dir "$gd"
    for d in $MAGPIE_TOOLCHAIN_DIRS_DARWIN; do
      magpie_add_read_dir "$d"
    done
  else
    # A GAMS found outside ~/gams (any PATH install, symlink already
    # resolved to its real folder) must be readable in the sandbox too
    # - but never $HOME itself, which the profile deliberately hides.
    gd=$(magpie_gams_sysdir 2>/dev/null) || gd=""
    case $gd in
      ""|"$HOME/gams"|"$HOME/gams"/*|"$HOME") gd="" ;;
    esac
    magpie_add_read_dir "$HOME/gams"
    magpie_add_read_dir "$gd"
    magpie_add_read_dir "$HOME/.TinyTeX"
    # Source package builds (start.R installs ~300 packages, dozens
    # with C/Fortran code): the /usr/bin gcc driver spawns cc1/cc1plus
    # and collect2 from trees nono's system groups do not cover, and
    # every compile reads /usr/include. Without these the renv stack
    # dies on "cc1: posix_spawn: Permission denied".
    for d in $MAGPIE_TOOLCHAIN_DIRS; do
      magpie_add_read_dir "$d"
    done
    # start.R's requirements check probes system packages via
    # dpkg-query; without the status DB it silently reports every
    # system dependency as missing.
    for d in $MAGPIE_DPKG_DIRS; do
      magpie_add_read_dir "$d"
    done
  fi
  # R must be VISIBLE in the sandbox, not just executable: apt R keeps
  # Renviron and the base library under its home (/usr/lib/R), the
  # course stack under a site-library - nono's default groups cover
  # neither, and R died inside the sandbox with "cannot find system
  # Renviron". Query home + library paths unsandboxed; skip silently
  # when no R is present.
  if command -v Rscript >/dev/null 2>&1; then
    oldIFS=$IFS
    IFS='
'
    for rd in $(Rscript -e 'cat(R.home()); cat("\n"); cat(.libPaths(), sep = "\n")' \
      2>/dev/null); do
      magpie_add_read_dir "$rd"
    done
    IFS=$oldIFS
    # Debian/Ubuntu: the R home's etc/ is a REAL folder holding SYMLINKED
    # files (Renviron, ldpaths, repositories -> MAGPIE_R_ETC_DIR). The grant
    # on the R home does not follow links out of its tree, and R dies inside
    # the sandbox without its Renviron (no EDITOR -> utils .onLoad error), so
    # the target folder needs its own read entry. Asking R for it is not
    # enough: it is one call whose silence used to go unnoticed, and two bench
    # runs then rebuilt the profile without the entry and every sandboxed R
    # died mid-gate (I23). The known folder is therefore granted by name, and
    # R's own answer only covers layouts that keep it elsewhere.
    magpie_add_read_dir "$MAGPIE_R_ETC_DIR"
    rd_etc=$(Rscript -e 'p <- file.path(R.home("etc"), "Renviron"); if (file.exists(p)) cat(dirname(normalizePath(p)))' \
      2>/dev/null)
    if [ -z "$rd_etc" ]; then
      magpie_log "R etc target unresolved (R did not answer) - profile keeps the $MAGPIE_R_ETC_DIR grant alone"
    fi
    magpie_add_read_dir "$rd_etc"
  fi
  # R user dirs (tools::R_user_dir): packages cache into them AT LOAD
  # TIME - readable AND writable, created by magpie_register_caches
  # before this step runs. Newline-IFS loop (paths may hold spaces, no
  # process substitution): the same pattern as the read list below.
  write_extra=""
  oldIFS=$IFS
  IFS='
'
  for d in $(magpie_r_user_dirs); do
    magpie_add_read_dir "$d"
    write_extra="$write_extra      \"$d\",
"
  done
  IFS=$oldIFS
  read_extra=""
  # The GAMS.framework entry is listed even when this machine lacks it
  # (the harness cannot fake /Library, and magpie_install_gams only
  # reports success with that folder present). Its Resources folder
  # holds the gams the sandbox runs - and the gamslice.txt the licence
  # step writes when a framework gamslice exists - so the whole
  # framework stays readable. $gfw was derived from
  # MAGPIE_GAMS_FRAMEWORK_DIR above, and the read list already excludes
  # its sub-trees, so the root appears exactly once.
  if [ "$MAGPIE_OS" = "darwin" ]; then
    read_extra="      \"$gfw\",
"
  fi
  oldIFS=$IFS
  IFS='
'
  for d in $MAGPIE_READ_DIRS; do
    read_extra="$read_extra      \"$d\",
"
  done
  IFS=$oldIFS
  # The sandboxed gate child re-executes this very file (--check-only)
  # and reads the course handle file; $HOME itself is not readable in
  # the sandbox: list both files readable. The script path is the
  # (relocated, native) MAGPIE_SELF; a moved script regenerates the
  # profile through the marker check.
  rf=""
  for mf in "${MAGPIE_SELF:-}" "$MAGPIE_HANDLE_FILE"; do
    if [ -n "$mf" ] && [ -f "$mf" ]; then
      rf="$rf{ \"path\": \"$mf\" }, "
    fi
  done
  read_file_entry=""
  if [ -n "$rf" ]; then
    rf=${rf%", "}
    read_file_entry="    \"read_file\": [ $rf ],
"
  fi
  cat > "$tmp" <<EOF
{
  "meta": {
    "name": "magpie-profile",
    "description": "MAgPIE course: opencode + GAMS + R + TinyTeX (setup v$MAGPIE_PROFILE_SCHEMA)"
  },
  "extends": ["nolabs-ai/opencode"],
  "filesystem": {
    "read": [
$read_extra      "$MADRAT_MAINFOLDER",
      "$RENV_PATHS_CACHE"
    ],
$read_file_entry    "write": [
$write_extra      "$MADRAT_MAINFOLDER",
      "$RENV_PATHS_CACHE"
    ]
  }
}
EOF
  if ! verr=$(nono profile validate "$tmp" 2>&1); then
    # nono's real complaint belongs in the log: a bare "failed
    # validation" leaves whoever reads the feed guessing (that is how
    # the 2026-11 course run went blind). Log all of it, banner
    # included - a cap cut off the real error once. The rejected
    # candidate rides along on ONE line: the failure post carries the
    # last 25 log lines, and a 60-line JSON dump would push the actual
    # diagnostics out of that tail.
    magpie_log "generated nono profile failed validation: $verr"
    magpie_log "rejected candidate: $(tr '\n' ' ' < "$tmp" 2>/dev/null | tr -s ' ')"
    rm -f "$tmp"
    return 1
  fi
  if [ -f "$f" ]; then
    if cmp -s "$tmp" "$f"; then
      magpie_log "nono profile magpie-profile: already in place"
    elif grep -q '"description".*"MAgPIE course' "$f" 2>/dev/null; then
      # Carries our marker: written by this script (an older schema
      # version) - regenerate, keep the old copy as .bak. A hand-made
      # profile keeps no marker and is left alone.
      cp "$f" "$f.bak" 2>/dev/null || true
      mv "$tmp" "$f"
      magpie_log "nono profile regenerated (stale generated copy kept as $f.bak)"
      return 0
    else
      magpie_log "nono profile $f was changed - keeping it (delete it to regenerate)"
    fi
    rm -f "$tmp"
    return 0
  fi
  mv "$tmp" "$f"
  magpie_log "created nono profile: $f"
}

magpie_step_magpie_profile() {
  if ! magpie_retry 3 magpie_build_nono_profile; then
    magpie_step_failed "magpie-profile build"
  fi
  magpie_log "nono profile magpie-profile in place"
}

# ---------------- magpie clone ----------------

magpie_clone_body() {
  repo="$HOME/magpie"
  # The entry no longer creates ~/magpie: only this step (the clone
  # itself) may make the folder the clone lives in.
  mkdir -p "$repo" || return 1
  git -C "$repo" init -q || return 1
  git -C "$repo" remote get-url origin >/dev/null 2>&1 \
    || git -C "$repo" remote add origin "$MAGPIE_MAGPIE_URL" || return 1
  branch=$(GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=30 \
    git -C "$repo" ls-remote --symref origin HEAD 2>/dev/null \
    | awk '/^ref:/ {print $2; exit}' | sed 's@^refs/heads/@@')
  if [ -z "$branch" ]; then
    magpie_log "could not read default branch from origin"
    return 1
  fi
  GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=30 \
    git -C "$repo" fetch origin "+refs/heads/$branch:refs/remotes/origin/$branch" \
    || return 1
  git -C "$repo" checkout -q -B "$branch" "origin/$branch" || return 1
}

# A finished clone resolves HEAD. An interrupted fetch leaves .git
# without a checkout - existence of .git alone is not enough. The .git
# test first: without it, git would walk up into a parent repository.
magpie_clone_ok() {
  [ -e "$HOME/magpie/.git" ] && \
    git -C "$HOME/magpie" rev-parse HEAD >/dev/null 2>&1
}

# Normalise a git URL for comparison: strip scheme, user@, the
# scp-style colon, the trailing .git and any trailing slash.
magpie_url_key() {
  u=$1
  # A trailing slash is spelling, not another path.
  while [ "${u%/}" != "$u" ]; do
    u=${u%/}
  done
  u=${u%.git}
  case $u in
    *://*) u=${u#*://}; u=${u#*@} ;;
  esac
  case $u in
    *@*) u=${u#*@} ;;
  esac
  # scp-style host:path (no slash in the host part) -> host/path
  case $u in
    *:*)
      case ${u%%:*} in
        */*) ;;
        *) u="${u%%:*}/${u#*:}" ;;
      esac
      ;;
  esac
  printf '%s\n' "$u"
}

# True when an existing origin can serve as the magpie source: the
# configured URL (normalised - ssh vs https and .git differences are
# cosmetic), the official org/repo, or the same repo name under any
# owner (a fork the student pushed).
magpie_clone_url_ok() {
  want=$(magpie_url_key "$MAGPIE_MAGPIE_URL")
  have=$(magpie_url_key "$1")
  [ "$have" = "$want" ] && return 0
  case $have in
    magpiemodel/magpie|*/magpiemodel/magpie) return 0 ;;
  esac
  [ "${have##*/}" = "${want##*/}" ] && [ -n "${have##*/}" ] && return 0
  return 1
}

# ~/magpie holds something that is not the clone. Move it out of the way
# under a dated name and let the clone proceed - a student folder is
# never deleted. $1 is why (log only, it names the offending origin or
# entry). A move that fails is the old hard fail: cloning over a folder
# that could not be saved would lose it.
magpie_move_magpie_aside() {
  reason=$1
  name="magpie-$(date +%Y-%m-%d)"
  # A second bad folder on the same day gets the time too, so neither
  # move can overwrite or nest into the first.
  if [ -e "$HOME/$name" ]; then
    name="$name-$(date +%H%M%S)"
  fi
  if ! move_msg=$(mv "$HOME/magpie" "$HOME/$name" 2>&1); then
    magpie_log "magpie: move failed: $move_msg"
    magpie_fail "magpie folder exists but is not a magpie clone - move it away or delete it"
  fi
  magpie_log "magpie: $reason - moved ~/magpie to ~/$name"
  magpie_say "[$(magpie_now)] - your old ~/magpie folder was not the magpie clone - it is now ~/$name, you can delete it when you no longer need it"
  magpie_report "setup: moved non-clone magpie folder aside"
}

magpie_clone_magpie() {
  blocker=""
  if [ -e "$HOME/magpie" ] && [ ! -d "$HOME/magpie" ]; then
    # A plain file cannot be listed, so the entry loop below never sees it.
    magpie_move_magpie_aside "not a folder"
  elif [ -d "$HOME/magpie/.git" ]; then
    cur=$(git -C "$HOME/magpie" remote get-url origin 2>/dev/null)
    if [ -n "$cur" ] && ! magpie_clone_url_ok "$cur"; then
      magpie_move_magpie_aside "origin $cur"
    else
      if [ -n "$cur" ] && [ "$cur" != "$MAGPIE_MAGPIE_URL" ]; then
        magpie_log "magpie: origin is $cur (not the configured URL) - using the existing clone"
      fi
      if magpie_clone_ok; then
        magpie_log "magpie: already cloned"
        return 0
      fi
      magpie_log "magpie: interrupted clone found - healing"
    fi
  fi
  # shellcheck disable=SC2045  # ls -A: own-file allowlist check includes dotfiles.
  for entry in $(ls -A "$HOME/magpie" 2>/dev/null); do
    case $entry in
      # Belt-and-braces: the legacy sweep at entry moves these names
      # out of ~/magpie before the guard runs, but the allowlist stays
      # - a file the sweep could not remove must still not block the
      # clone. setup-help.txt + setup-help-profile.json: copies
      # distributed before the AI help block was removed may have left
      # them there (the .json held a rejected profile - written
      # exactly by the runs that never reached the clone).
      .git|setup-log.txt|setup-help.txt|setup-help-profile.json| \
      .setup-finished|.setup.lock| \
      .keepalive.pid|.setup-fullrun-ok|opencode-dl.tgz|opencode-extract| \
      nono-dl.tar.gz|nono-extract|setup-dl-*) ;;
      *)
        blocker=$entry
        break
        ;;
    esac
  done
  # Shared block ends here: what a blocker means is this script's call.
  if [ -n "$blocker" ]; then
    magpie_move_magpie_aside "unexpected entry $blocker"
  fi
  magpie_say_progress "magpie" "about 2-5 min"
  if ! magpie_retry 3 magpie_clone_body; then
    magpie_step_failed "magpie clone"
  fi
  magpie_say "OK: magpie downloaded (~/magpie)"
}

# ---------------- renv library ----------------

# The project library load test - the R library check line's probe.
magpie_renv_lib_ok() {
  ( cd "$HOME/magpie" \
    && Rscript -e 'suppressMessages(library(lucode2)); suppressMessages(library(gms))' \
  ) >/dev/null 2>&1
}

# ---------------- macOS SDK pin (6.9) ----------------

# A damaged Command Line Tools SDK kills every source compile in the
# linker ("tapi error: malformed file ... unknown architecture" in its
# .tbd files) - observed on Beaver430's macOS 26.6.2, where xcrun
# resolves to a broken MacOSX27.0.sdk. Probe-link a trivial C program
# with the default toolchain; only on failure hunt the installed SDKs,
# newest first, and adopt the first one that links. Auto-detect, never a
# hardcoded SDKROOT: the broken SDK differs per machine and healthy
# machines pay one probe. Sandboxed children never run this (they must
# not compile); they get SDKROOT spelled into their env list by the two
# nono call sites. Second call is a no-op.
magpie_mac_pin_sdk() {
  if [ "$MAGPIE_OS" != "darwin" ]; then
    return 0
  fi
  if [ -n "${MAGPIE_SDK_PIN_DONE:-}" ]; then
    return 0
  fi
  MAGPIE_SDK_PIN_DONE=1
  probedir="$MAGPIE_SETUP_DIR/.sdk-probe"
  rm -rf "$probedir"
  mkdir -p "$probedir"
  printf 'int main(void){return 0;}\n' > "$probedir/pin.c"
  if out=$(cc -o "$probedir/pin" "$probedir/pin.c" 2>&1); then
    rm -rf "$probedir"
    magpie_log "macOS SDK probe: default toolchain links - no SDK pin needed"
    return 0
  fi
  # Keep the failure visible for the FAIL upload's log tail (trimmed).
  failtail=$(printf '%s\n' "$out" | tail -n 5 | tr '\n' ' ')
  magpie_log "macOS SDK probe: default toolchain cannot link: $failtail"
  # shellcheck disable=SC2010,SC2045,SC2046  # fixed name shape; sort -r = newest first.
  for name in $(ls -1 "$MAGPIE_MAC_SDKS_DIR" 2>/dev/null | grep -E \
    '^MacOSX.*\.sdk$' | sort -r); do
    sdk="$MAGPIE_MAC_SDKS_DIR/$name"
    if SDKROOT="$sdk" cc -o "$probedir/pin" "$probedir/pin.c" >/dev/null 2>&1; then
      rm -rf "$probedir"
      SDKROOT="$sdk"
      export SDKROOT
      MAGPIE_SDK_PIN="$sdk"
      magpie_log "macOS SDK pin: adopted $sdk"
      magpie_say "Note: a damaged macOS SDK was bypassed - tell the TA"
      return 0
    fi
  done
  rm -rf "$probedir"
  # Remembered for the FAIL post: "nothing links, unpinned" must never
  # print as "default toolchain links" - the opposite reading.
  MAGPIE_SDK_PIN_NOLINK=1
  magpie_log "macOS SDK pin: no installed SDK links - continuing unpinned; the run will fail the same way, the probe tail above says why"
  return 0
}

# ---------------- checks (unsandboxed + sandbox child) ----------------

# One accumulated result line: "PASS gams ..." etc.
magpie_check_line() {
  MAGPIE_CHECK_RESULTS="$MAGPIE_CHECK_RESULTS
$1 $2"
}

magpie_run_checks() {
  MAGPIE_CHECK_RESULTS=""

  gout=$(magpie_probe_gams_banner)
  gprobe=$?
  lic_named=""
  lic_banner=""
  if [ "$gprobe" = 1 ]; then
    magpie_check_line FAIL "gams not installed - rerun this file"
  elif [ "$gprobe" = 2 ]; then
    magpie_check_line FAIL "gams licence check needs a temp folder - free space in /tmp and rerun this file"
  else
    # The course-licence PASS reads the banner whenever the licensee
    # constant is set - embedded or not: a banner that carries the
    # course licensee IS the course licence, however it got installed
    # (rerun with a filled script, TA setup, magpie-opencode.sh).
    # Without an embedded gamslice the banner must additionally show no
    # demo/expired wording, so a demo can never pose as the course
    # licence. lic_named (constant + pasted licence) keeps the strict
    # plan where the name outranks demo wording. A VALID banner with-
    # out the course name PASSes with a tell-the-TA note: the student's
    # licence works, only its owner is foreign - the TA confirms the
    # solvers fit magpie.
    if [ -n "$MAGPIE_COURSE_LICENSEE" ] && magpie_licence_embedded; then
      lic_named=1
    fi
    if [ -n "$MAGPIE_COURSE_LICENSEE" ] \
      && printf '%s\n' "$gout" | grep -qiF "$MAGPIE_COURSE_LICENSEE"; then
      lic_banner=1
    fi
    if [ -n "$lic_banner" ] \
      && { [ -n "$lic_named" ] \
        || ! printf '%s\n' "$gout" | grep -qiE "demo|expired"; }; then
      magpie_check_line PASS "gams (course licence found)"
    elif printf '%s\n' "$gout" | grep -qiE "demo|expired"; then
      if [ -n "${MAGPIE_NO_COURSE_LICENCE:-}" ]; then
        # Declared licence-free mode: the demo licence is what this
        # machine is meant to have. Not a failure - but it cannot solve
        # the course model, so the solve and the full run stay untested
        # and everything after this says so (MAGPIE_SOLVE_UNTESTED).
        MAGPIE_SOLVE_UNTESTED=1
        magpie_check_line SKIP "gams (course licence absent - the solve and the full run are NOT tested)"
      else
        magpie_check_line FAIL "gams runs only with the free demo licence - the course licence file is missing - rerun this file"
      fi
    elif printf '%s\n' "$gout" | grep -qiE "license is valid|licensee"; then
      if [ -n "$MAGPIE_COURSE_LICENSEE" ]; then
        magpie_check_line PASS "gams (licence not the course licence - tell the TA)"
      else
        magpie_check_line PASS "gams (license found)"
      fi
    else
      magpie_check_line FAIL "gams found but its licence file is missing - rerun this file"
    fi
  fi

  if command -v git >/dev/null 2>&1; then
    v=$(git --version | awk '{print $3}')
    major=${v%%.*}
    rest=${v#*.}
    minor=${rest%%.*}
    if [ "$major" -gt 2 ] || { [ "$major" -eq 2 ] && [ "$minor" -ge 23 ]; }; then
      magpie_check_line PASS "git $v"
    else
      magpie_check_line FAIL "git $v older than 2.23 - tell the course team"
    fi
  else
    magpie_check_line FAIL "git not found - rerun this file"
  fi

  if command -v Rscript >/dev/null 2>&1; then
    # --vanilla: a pure version test must not depend on the project
    # .Rprofile (gate child runs from ~/magpie, where renv's
    # bootstrap has no business deciding whether R "exists").
    if Rscript --vanilla -e 'quit(status = if (getRversion() >= "4.3") 0 else 1)' 2>/dev/null; then
      magpie_check_line PASS "R $(Rscript --vanilla -e 'cat(as.character(getRversion()))' 2>/dev/null)"
    else
      magpie_check_line FAIL "R older than 4.3 - tell the course team"
    fi
  else
    magpie_check_line FAIL "Rscript not found - rerun this file"
  fi

  if command -v pandoc >/dev/null 2>&1; then
    magpie_check_line PASS "pandoc $(pandoc --version | head -n 1 | awk '{print $2}')"
  else
    magpie_check_line FAIL "pandoc not found - rerun this file"
  fi

  if command -v tex >/dev/null 2>&1; then
    magpie_check_line PASS "tex (TinyTeX)"
  else
    magpie_check_line FAIL "tex not found - rerun this file"
  fi

  # R libraries. The libraries only exist once the full run installed
  # them - so the load test runs from the full-run marker onwards
  # (a root renv.lock never exists in course clones: start.R snapshots
  # into the run folder only). Parent only: a Landlock denial on this
  # probe would block the gate with a message the student cannot act
  # on, and the sandboxed full run that follows tests the library far
  # better.
  fullrel=$(magpie_fullrel)
  if [ -n "$fullrel" ] && [ -z "${MAGPIE_CHECK_ONLY:-}" ]; then
    if magpie_renv_lib_ok; then
      magpie_check_line PASS "R libraries (lucode2, gms load)"
    else
      magpie_check_line FAIL "R libraries incomplete - in ~/magpie run: Rscript start.R once"
    fi
  fi

  # Full default run: marker + artifacts only - cheap and read-only.
  # The gate child never sees a marker (the work dir stays OUTSIDE the
  # profile - spec 6.7), so this line prints in the parent only and the
  # child's marker check stays silent. No marker is "not yet", not a
  # skipped check: the step at the end of this setup runs it and the
  # verdict block reports the outcome, so nothing is printed here.
  if [ -n "${MAGPIE_SOLVE_UNTESTED:-}" ]; then
    magpie_check_line SKIP "full run (prevented by the absent course licence, not by the flag)"
  elif [ "${MAGPIE_FULL_RUN:-1}" = "0" ]; then
    magpie_check_line SKIP "full run (skipped via MAGPIE_FULL_RUN=0)"
  elif [ -n "$fullrel" ]; then
    if magpie_full_run_complete "$HOME/magpie/$fullrel"; then
      magpie_check_line PASS "full run ($fullrel)"
    else
      magpie_check_line FAIL "full run artifacts missing - rerun this file"
    fi
  fi

  magpie_say ""
  magpie_say "system: $(uname -s) $(uname -m) | code name: $MAGPIE_HANDLE"
  printf '%s\n' "${MAGPIE_CHECK_RESULTS#"
"}" >&4

  if [ -n "${MAGPIE_CHECK_ONLY:-}" ]; then
    magpie_report "sandbox check result$MAGPIE_CHECK_RESULTS"
  else
    magpie_report "check result$MAGPIE_CHECK_RESULTS"
  fi

  if printf '%s\n' "$MAGPIE_CHECK_RESULTS" | grep -q '^FAIL'; then
    return 1
  fi
  return 0
}

# Final gate: the same checks again, inside the course sandbox.
# PATH and the cache dirs are passed explicitly - bash does not source
# rc files here.
magpie_sandbox_gate() {
  if [ -z "${MAGPIE_SELF:-}" ]; then
    magpie_fail "sandbox gate: cannot locate this file - run it as a file, not pasted"
  fi
  texbin=$(magpie_texbin)
  # Licence-free mode is spelled out here the way PATH and the cache
  # folders are, so the child's declaration is visible in the call.
  licmode=""
  if [ -n "${MAGPIE_NO_COURSE_LICENCE:-}" ]; then
    licmode="MAGPIE_NO_COURSE_LICENCE=1"
  fi
  # I16 SDK pin (6.9): same spelled-into-the-call pattern, empty unless
  # the probe adopted an SDK.
  sdkword=""
  if [ -n "${MAGPIE_SDK_PIN:-}" ]; then
    sdkword="SDKROOT=$MAGPIE_SDK_PIN"
  fi
  magpie_say "Final check inside the course sandbox..."
  # The child's stdout+stderr are appended to the log - nothing of the
  # child (nor of nono itself) reaches the screen: the parent has
  # already printed the check block, so a tee would duplicate it.
  # --allow-cwd: the course runs from ~/magpie (this subshell's cwd) -
  # without the flag nono interactively prompts "Share cwd read+write?"
  # before applying the sandbox.
  # shellcheck disable=SC2086  # $licmode/$sdkword: empty or one assignment, never a list.
  ( cd "$HOME/magpie" && nono run --profile magpie-profile --allow-cwd -- \
    env MAGPIE_CHECK_ONLY=1 $licmode $sdkword "PATH=${texbin:+$texbin:}$PATH" \
    "MADRAT_MAINFOLDER=$MADRAT_MAINFOLDER" "RENV_PATHS_CACHE=$RENV_PATHS_CACHE" \
    "RENV_CONFIG_INSTALL_TRANSACTIONAL=false" \
    "MAGPIE_REPORT_FILE=${MAGPIE_REPORT_FILE:-}" \
    bash "$MAGPIE_SELF" --check-only ) \
    >> "$MAGPIE_SETUP_DIR/setup-log.txt" 2>&1
  rc=$?
  if [ "$rc" -eq 0 ]; then
    magpie_say "OK: sandbox check passed"
  fi
  return "$rc"
}

# ---------------- full default run (sandboxed) ----------------

# Solve + default postprocessing done? The run-folder submit.R stops
# without fulldata.gdx, and report.rds/report.mif are written by the
# last default output script (rds_report). full.lst = GAMS listing.
magpie_full_run_complete() {
  [ -f "$1/fulldata.gdx" ] && [ -f "$1/full.lst" ] \
    && [ -f "$1/report.rds" ] && [ -f "$1/report.mif" ]
}

# Marker content (output/<run folder>) or "" - one place, three users:
# the checks, the verdict block and the log's final line. The marker
# file itself lives in the work dir; the path it stores stays relative
# to the clone ("$HOME/magpie/$fullrel" wherever it is used).
magpie_fullrel() {
  if [ -f "$MAGPIE_SETUP_DIR/.setup-fullrun-ok" ]; then
    cat "$MAGPIE_SETUP_DIR/.setup-fullrun-ok" 2>/dev/null || echo ""
  else
    echo ""
  fi
}

# Run folders under output/, newest first ("" if none). Folder names
# are default_<timestamp> (cfg$results_folder), so lexical = time order,
# and they match a fixed pattern: no spaces, nothing to re-glob.
magpie_run_folders() {
  out="$HOME/magpie/output"
  if [ ! -d "$out" ]; then
    return 0
  fi
  # shellcheck disable=SC2010
  ls -1 "$out" 2>/dev/null | grep -E \
    '^default_[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}\.[0-9]{2}\.[0-9]{2}$' | sort -r
}

# Newest run folder, complete or not - the one a FAILED run leaves
# behind (magpie_latest_full_run only answers COMPLETE folders, and a run
# that died in its renv has none).
magpie_latest_run_any() {
  magpie_run_folders | head -n 1
}

# That folder's run renv log ("" if none). The install detail lives ONLY
# here: the console carries renv's summary line, while the tar-level
# error that explains a damaged download stays in this file (I17).
magpie_run_renv_log() {
  name=$(magpie_latest_run_any)
  if [ -n "$name" ] && [ -f "$HOME/magpie/output/$name/log_renv.txt" ]; then
    printf '%s\n' "$HOME/magpie/output/$name/log_renv.txt"
  fi
}

# Did THIS attempt die on a damaged download? $1 = newest run folder
# BEFORE the attempt: only a folder the attempt itself created opens
# this branch, or one old run's log would reopen it on every later
# failure. Only the run renv log holds the signature - the console shows
# renv's summary line, never the tar error.
magpie_run_renv_damaged() {
  name=$(magpie_latest_run_any)
  if [ -z "$name" ] || [ "$name" = "$1" ]; then
    return 1
  fi
  grep -qE 'truncated gzip input|error decompressing archive' \
    "$HOME/magpie/output/$name/log_renv.txt" 2>/dev/null
}

# Newest complete run folder under output/ ("" if none).
magpie_latest_full_run() {
  # shellcheck disable=SC2046
  for name in $(magpie_run_folders); do
    if magpie_full_run_complete "$HOME/magpie/output/$name"; then
      printf '%s\n' "$name"
      return 0
    fi
  done
  return 0
}

# macOS only: keep the machine awake through sandboxed children. A
# function wrapper, never a word-split "$pre" string: word splitting
# depends on IFS, and mac-bench r1 proved IFS can hold no space at gate
# time on a real machine - "caffeinate -is" then ran as ONE command
# word (127) and the gate died. "$@" passes the child command whole.
magpie_caff() {
  if [ "$MAGPIE_OS" = "darwin" ]; then
    caffeinate -is "$@"
  else
    "$@"
  fi
}

# Run one sandboxed course child: $1 = its PATH, $2 = the bash -c
# payload, run from ~/magpie inside the course profile. The full run
# and the library probe/repair share this exact invocation and env.
# The start.R prompt answers are piped to every child: a read nobody
# uses is harmless, a prompt left unfed crashes the session.
# --allow-cwd is mandatory: without the flag the piped answers would
# hit nono's cwd prompt instead of the child's.
magpie_sandboxed_run() {
  MAGPIE_FULL_RUN_ANSWERS=$(printf 'y\ny')
  # I16 SDK pin (6.9): spelled into the env list like the cache dirs
  # (an export in the parent alone would not reach the child).
  sdkword=""
  if [ -n "${MAGPIE_SDK_PIN:-}" ]; then
    sdkword="SDKROOT=$MAGPIE_SDK_PIN"
  fi
  # shellcheck disable=SC2086  # $sdkword is empty or one assignment, never a list.
  printf '%s\n' "$MAGPIE_FULL_RUN_ANSWERS" | ( cd "$HOME/magpie" && magpie_caff nono run --profile magpie-profile --allow-cwd -- \
    env "MADRAT_MAINFOLDER=$MADRAT_MAINFOLDER" "RENV_PATHS_CACHE=$RENV_PATHS_CACHE" \
    "RENV_CONFIG_INSTALL_TRANSACTIONAL=false" \
    "PATH=$1" "MAGPIE_REPORT_FILE=${MAGPIE_REPORT_FILE:-}" $sdkword \
    bash -c "$2" )
}

# $1: PATH for the sandboxed child (tex + GAMS dirs included).
magpie_full_run_body() {
  # start.R's top block (renv active: every course machine) can ask
  # exactly two questions, in this order: "Update now? (Y/n)" when
  # the live feed is ahead of the installed set - near-certain on a
  # first run, because the .Rprofile bootstrap hydrates graph-resolved
  # versions, not feed-latest - and "Try to fix automatically? (Y/n)"
  # when DESCRIPTION bounds are unmet. Both read gms::getLine, both
  # treat an empty line as YES and crash at EOF (character(0) through
  # the &&), and both WANT yes: skipping a bound fix is how runs die
  # mid-way (the 2026-11 "no package called 'lucode2'" halts), and an
  # update that stops the session (piamenv::stopIfLoaded - gms is
  # loaded by the ask itself) lands its renv writes on disk first and
  # is healed by the fresh R session in magpie_step_full_run. Piping
  # y to BOTH therefore stays prompt-count-independent - no branch on
  # renv.lock, which never exists at the repo root by design (start.R
  # snapshots into renv/archive only; magpie's own .Rprofile says so).
  # Not </dev/null - EOF crashes the && in either prompt.
  # shellcheck disable=SC2016  # $HOME expands in the sandbox child, not here.
  magpie_sandboxed_run "$1" \
    'cd "$HOME/magpie" && Rscript start.R runscripts=default.R submit=direct'
}

# Load every package the default run needs, sandboxed (I21: the old
# two-package probe passed machines whose run could not install or load
# its own packages - measured, Lynx631 2026-12-10, four gate passes then
# four run failures). lucode2 and gms are start.R's entry packages, the
# rest is the measured failing set; a suppressMessages(library()) per
# package, every unloadable one reported by name on its own marker
# line, no installs inside the probe. On a fresh clone magpie's project
# .Rprofile bootstrap (hydrate rmarkdown, then all) executes inside
# this probe session: the same work the run would do, just run earlier,
# where a failure costs minutes instead of an announced hour (I11: a
# partial library never self-heals - the bootstrap only fires on an
# exactly-renv library). Both gate children stream into the gate child
# log as well as the setup log: what they print is the only record of
# WHY the library is not ready (I18).
magpie_probe_r_library() {
  # The probe's R source, one clause per line, assembled into a single command
  # line - how it reaches the logs.
  # shellcheck disable=SC2016  # $HOME expands in the sandbox child, not here.
  probecmd='cd "$HOME/magpie" && Rscript -e "bad <- character(0); '
  probecmd="$probecmd"'report <- function(p, e) { '
  probecmd="$probecmd"'cat(\"[MAGPIE-GATE-UNLOADABLE] \", p, \"\\n\", '
  probecmd="$probecmd"'conditionMessage(e), \"\\n\", sep = \"\"); '
  probecmd="$probecmd"'bad <<- c(bad, p) }; '
  probecmd="$probecmd"'tryCatch(suppressMessages(library(lucode2)), '
  probecmd="$probecmd"'error = function(e) report(\"lucode2\", e)); '
  probecmd="$probecmd"'tryCatch(suppressMessages(library(gms)), '
  probecmd="$probecmd"'error = function(e) report(\"gms\", e)); '
  probecmd="$probecmd"'for (p in c(\"luplot\", \"luscale\", \"m4fsdp\", \"madrat\", \"magpie4\", '
  probecmd="$probecmd"'\"mrcommons\", \"remulator\", \"data.table\")) { '
  probecmd="$probecmd"'tryCatch(suppressMessages(library(p, character.only = TRUE)), '
  probecmd="$probecmd"'error = function(e) report(p, e)) }; '
  probecmd="$probecmd"'if (length(bad) > 0) quit(status = 1)"'
  magpie_sandboxed_run "$1" "$probecmd" 2>&1 | tee -a "$MAGPIE_GATE_CHILD_LOG"
  return "${PIPESTATUS[0]}"
}

# The one repair, mirroring that .Rprofile bootstrap: rmarkdown first
# (only this order catches the Rmd-file dependencies), then all. Nothing
# is silenced here: renv prints its reason and still exits 0 when an
# install fails (measured, renv 1.2.4), so its words are the only evidence
# of what went wrong, and they have to survive into the failure post (I18).
magpie_repair_r_library() {
  # shellcheck disable=SC2016  # \$HOME expands in the sandbox child, not here.
  magpie_sandboxed_run "$1" \
    "cd \"\$HOME/magpie\" && Rscript -e 'renv::hydrate(\"rmarkdown\", prompt = FALSE); renv::hydrate(prompt = FALSE, report = FALSE)'" \
    2>&1 | tee -a "$MAGPIE_GATE_CHILD_LOG"
  return "${PIPESTATUS[0]}"
}

# An interrupted R install leaves a 00LOCK-<pkg> directory inside the
# target library, and every later install there then refuses - so a
# stale 00LOCK-renv blocks the .Rprofile bootstrap, the probe AND the
# repair forever. Clear them before probing. Parent-side (full
# filesystem access; the profile is unchanged). Only 00LOCK-*
# directories below the magpie renv library are removed - lock depth
# varies by platform; never the cache, never renv/staging. The same
# find hands the paths straight to rm (-exec ... +): no shell ever
# re-reads a path, so no characters - newlines in $HOME included -
# can send rm outside the library; the -print list serves the log
# only. No liveness check: one setup runs at a time on a course
# machine. Never fails the gate: always returns 0.
magpie_clear_install_locks() {
  libroot="$HOME/magpie/renv/library"
  if [ ! -d "$libroot" ]; then
    return 0
  fi
  locks=$(find "$libroot" -type d -name '00LOCK-*' -print -exec rm -rf {} +)
  if [ -z "$locks" ]; then
    return 0
  fi
  n=$(printf '%s\n' "$locks" | awk 'END {print NR}')
  locklist=$(printf '%s\n' "$locks" | tr '\n' ' ')
  magpie_log "cleared $n stale R install lock dir(s): $locklist"
  return 0
}

# The non-transactional install (I18's fix) introduced a failure class
# renv cannot see: a package DIRECTORY that exists but cannot be loaded
# (measured, Lynx631 2026-12-10: 'data.table' fails at dyn.load). renv
# counts such a package installed and never reinstalls it, so every
# hydrate repairs around it forever. When the probe names one, remove its
# library entry so the next hydrate reinstalls it. The entry is a directory
# on macOS and a symlink into the renv cache on Linux (both measured on
# bench), so both shapes are matched; rm unlinks a symlink and never follows
# it, so the cache itself is never touched. Scoped as strictly as the 00LOCK
# sweep above: parent-side, find hands its paths straight to rm (-exec ... +,
# never the shell), and only entries named exactly like a PROBED package at
# the platform/R-version/arch level (library/<platform>/R-<version>/<arch>/
# <pkg>: depth 4 below the library root - deeper same-named entries belong to
# some other package's files). Names the probe never reported are never
# touched even if some log line mentions them. What is removed is named in
# the log, one line per entry. Never fails the gate: always returns 0.
magpie_prune_unloadable_packages() {
  libroot="$HOME/magpie/renv/library"
  if [ ! -d "$libroot" ] || [ ! -s "$MAGPIE_GATE_CHILD_LOG" ]; then
    return 0
  fi
  # shellcheck disable=SC2086,SC2013  # word split is safe: each name is
  # validated against a fixed list below before anything uses it.
  for pkg in $(grep -E '^\[MAGPIE-GATE-UNLOADABLE\] ' "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null \
    | awk '{print $2}' | sort -u); do
    case " $MAGPIE_GATE_PROBE_PKGS " in
      *" $pkg "*) ;;
      *) continue ;;
    esac
    # -type l too: on Linux renv symlinks the library entry into its cache
    # (measured on bench-ubuntu-26.04-28-i21linux-v3), and find's default
    # mode calls that type l, not d - without this the prune matched
    # nothing there. rm on a symlink unlinks it and never follows it.
    removed=$(find "$libroot" -mindepth 4 -maxdepth 4 \
      \( -type d -o -type l \) -name "$pkg" \
      -print -exec rm -rf {} + 2>/dev/null)
    if [ -n "$removed" ]; then
      while IFS= read -r pkgdir; do
        magpie_log "pruned unloadable R package directory: $pkgdir"
      done <<EOF
$removed
EOF
    fi
  done
  return 0
}

# A cut download leaves a truncated archive in the renv cache, and renv
# reuses it forever: its parallel downloader counts a transfer as good
# once the file exists and is non-empty (the archive-validity check
# exists only in its sequential path), so nothing downstream ever looks
# inside the file. Every later install from that entry then dies on
# "truncated gzip input" - on a machine that did nothing wrong except
# have a weak link (I17, real case: callr and bslib after 50 minutes of
# downloads). Verify every cached archive with the same tar renv itself
# extracts with, and drop the damaged ones, so the next attempt simply
# downloads them again. Parent-side, the two renv cache roots only
# (RENV_PATHS_CACHE plus the macOS R user cache), paths straight from
# find -print0 into read -d '' so no name can split a delete. Capped: an
# incident damages a handful of entries, and emptying a cache would
# force a full re-download over the very link that caused it. The check
# runs only after tar has read a control archive it wrote itself - a
# missing or broken tar must never empty a cache. Parallel downloads
# stay: this prevents, and the run step's one sanctioned retry (6.10)
# recovers from damage a run causes itself. Never fails: returns 0.
magpie_sweep_damaged_downloads() {
  ctldir=$(mktemp -d 2>/dev/null) || return 0
  printf 'x\n' > "$ctldir/marker"
  if ! tar czf "$ctldir/ctl.tgz" -C "$ctldir" marker 2>/dev/null \
  || ! tar tzf "$ctldir/ctl.tgz" >/dev/null 2>&1; then
    rm -rf "$ctldir"
    magpie_log "damaged-package sweep skipped: tar cannot read a control archive"
    return 0
  fi
  rm -rf "$ctldir"
  set --
  for root in "$RENV_PATHS_CACHE" "$HOME/Library/Caches/org.R-project.R/R/renv"; do
    if [ -d "$root" ]; then
      set -- "$@" "$root"
    fi
  done
  if [ "$#" -eq 0 ]; then
    return 0
  fi
  cleared=$(find "$@" -type f \( -name '*.tgz' -o -name '*.tar.gz' \) -print0 2>/dev/null \
    | {
      swept=0
      capped=0
      while IFS= read -r -d '' pkg; do
        if [ "$swept" -ge 50 ]; then
          capped=1
          break
        fi
        if tar tzf "$pkg" >/dev/null 2>&1; then
          continue
        fi
        if rm -f -- "$pkg"; then
          printf '%s\n' "$pkg"
          swept=$((swept + 1))
        fi
      done
      if [ "$capped" = 1 ]; then
        printf '%s\n' MAGPIE-SWEEP-CAPPED
      fi
    })
  if [ -z "$cleared" ]; then
    return 0
  fi
  if printf '%s\n' "$cleared" | grep -q '^MAGPIE-SWEEP-CAPPED$'; then
    magpie_log "damaged-package sweep stopped at its 50 file cap"
  fi
  files=$(printf '%s\n' "$cleared" | grep -v '^MAGPIE-SWEEP-CAPPED$')
  if [ -n "$files" ]; then
    n=$(printf '%s\n' "$files" | awk 'END {print NR}')
    filelist=$(printf '%s\n' "$files" | tr '\n' ' ')
    magpie_log "cleared $n damaged package download(s): $filelist"
    magpie_say "damaged package downloads were cleared - they get downloaded again"
  fi
  return 0
}

# Delimits one pass of the gate inside the child log (I22): every
# child command of every pass is findable afterwards, so a verdict can
# say WHERE its quoted line was produced, and the repeat loop can read
# one pass out of the log without losing the others.
magpie_gate_mark() {
  printf -- '--- gate pass %s / %s ---\n' "$1" "$2" >> "$MAGPIE_GATE_CHILD_LOG"
}

# Readiness gate call: $1 = PATH for the sandboxed child, $2 = pass
# number for the child-log delimiters (default 1). Stale install locks
# first (they would block probe and repair alike). The announce covers
# the tar scan below too: unlike the lock sweep, that scan grows with
# the cache, so it must never run before "just wait". Then damaged
# cached downloads (they block every install until gone, and the hydrate
# below is itself a download), then probe; on failure the unloadable
# package directories named by the probe go first (renv would count
# them installed and never reinstall them, I21), then exactly ONE
# hydrate repair, then re-probe. The hydrate can take tens of minutes,
# so it is announced - never a silent long wait. Non-zero = library not
# ready; the caller owns the verdict. Never more than one repair per
# call: one hydrate already runs the whole install itself. Whether the
# machine deserves ANOTHER call is the repeat loop's decision
# (magpie_r_library_gate, I22), not this function's; it does not
# truncate the child log either - one gate cycle is one log. A pass that
# turned unloadable packages into loadable ones reports them (I22), after
# the re-probe and without touching the returned verdict.
magpie_r_library_ready() {
  gate_pass=${2:-1}
  magpie_clear_install_locks
  magpie_say_progress "R packages" "about 10-30 min, just wait"
  magpie_sweep_damaged_downloads
  magpie_gate_mark "$gate_pass" probe
  if magpie_probe_r_library "$1"; then
    return 0
  fi
  magpie_prune_unloadable_packages
  magpie_log "R library probe failed - one hydrate repair (rmarkdown first)"
  magpie_gate_mark "$gate_pass" repair
  if ! magpie_repair_r_library "$1"; then
    magpie_log "R library repair failed"
    return 1
  fi
  magpie_gate_mark "$gate_pass" reprobe
  if magpie_probe_r_library "$1"; then
    ready=0
  else
    ready=1
  fi
  # Reporting only: names what this pass actually fixed (I22), and can
  # never change the verdict this function returns.
  magpie_gate_post_repair "$gate_pass"
  if [ "$ready" = 0 ]; then
    return 0
  fi
  magpie_log "R library still incomplete after the repair"
  return 1
}

# One gate call is one child log. A run that calls the gate again would
# otherwise throw the first call's compiler text away for good, and a FAIL
# can only quote the call that produced it (measured, I22: the bench FAIL
# ran two calls, so the machine's files held only the last one). Keep a
# bounded tail of the call being replaced, and say so in the setup log.
# This file stays on the machine - only posts are capped and masked.
magpie_gate_rotate_child_log() {
  if [ -s "$MAGPIE_GATE_CHILD_LOG" ]; then
    tail -n 400 "$MAGPIE_GATE_CHILD_LOG" > "$MAGPIE_GATE_CHILD_LOG_PREV" 2>/dev/null \
      && magpie_log "gate: previous gate call's child log kept as ${MAGPIE_GATE_CHILD_LOG_PREV##*/}"
  fi
  : > "$MAGPIE_GATE_CHILD_LOG"
}

# The gate the steps call (I22). One repair per gate CALL stayed the
# rule, but since I18's non-transactional fix every repair pass keeps
# whatever compiled (measured, Lynx631 2026-12-10: the machine healed
# only because it was rerun five times in 75 minutes), so the gate now
# re-runs its own probe-repair-reprobe call while a pass measurably
# improves. Progress signal: the unloadable set the RE-PROBE already
# prints (zero extra R calls - the re-probe is part of every pass), and
# the install-failure names the repair already prints (renv's not-
# installed list and "failed for package 'X'" lines) from pass 2 on;
# a pass earns the next one only when one of those sets got strictly
# smaller. Stops at the first pass that improves nothing, at
# MAGPIE_GATE_MAX_PASSES repairs total, and when MAGPIE_GATE_TIME_BUDGET
# seconds are spent - a broken machine must not burn an hour in
# silence, students close the laptop. Every extra pass announces
# itself with what is left. The repair-exit-non-zero path never
# repeats: it ends inside the call without a re-probe, so the signal
# for that pass does not exist.
magpie_r_library_gate() {
  magpie_gate_rotate_child_log
  started=$(date +%s 2>/dev/null || echo 0)
  tprev=""
  rprev=""
  pass=0
  while :
  do
    pass=$((pass + 1))
    if [ "$pass" -gt 1 ]; then
      left=$(magpie_gate_left_names "$((pass - 1))")
      if [ -z "$left" ]; then
        left="unknown (see the setup log)"
      fi
      magpie_say_progress "R packages" \
        "repair pass $pass of at most $MAGPIE_GATE_MAX_PASSES - what is left: $left"
    fi
    if magpie_r_library_ready "$1" "$pass"; then
      return 0
    fi
    if ! grep -qF -- "--- gate pass $pass / reprobe ---" "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null; then
      magpie_log "gate: repair pass $pass ended before the re-probe - no progress signal"
      return 1
    fi
    tcur=$(magpie_gate_load_left "$pass")
    rcur=$(magpie_gate_install_failed "$pass")
    if [ "$pass" = 1 ]; then
      tprev=$(magpie_gate_load_left 1 probe)
    fi
    improved=""
    if [ "$(magpie_gate_set_size "$tcur")" -lt "$(magpie_gate_set_size "$tprev")" ]; then
      improved="fewer packages fail to load"
    elif [ "$pass" -gt 1 ] && [ -n "$rprev" ] && [ -n "$rcur" ] \
    && [ "$(magpie_gate_set_size "$rcur")" -lt "$(magpie_gate_set_size "$rprev")" ]; then
      improved="fewer packages failed to install"
    fi
    left=$(printf '%s\n' "$tcur" | tr '\n' ' ')
    if [ -z "$left" ]; then
      left="unknown (see the setup log)"
    fi
    if [ -z "$improved" ]; then
      magpie_log "gate: repair pass $pass improved nothing (left: $left) - stopping"
      return 1
    fi
    if [ "$pass" -ge "$MAGPIE_GATE_MAX_PASSES" ]; then
      magpie_log "gate: repair cap $MAGPIE_GATE_MAX_PASSES reached (left: $left) - stopping"
      return 1
    fi
    now=$(date +%s 2>/dev/null || echo 0)
    if [ $((now - started)) -ge "$MAGPIE_GATE_TIME_BUDGET" ]; then
      magpie_log "gate: time budget ${MAGPIE_GATE_TIME_BUDGET}s spent (left: $left) - stopping"
      return 1
    fi
    magpie_log "gate: repair pass $pass $improved - repeating (left: $left)"
    tprev="$tcur"
    rprev="$rcur"
  done
}

# Failure words renv and R print when a package cannot be fetched
# (measured against renv 1.2.4: "error downloading '<url>' [error code 7]",
# "unable to query available packages from the following repositories").
MAGPIE_GATE_NET='error downloading|unable to query available packages|unable to access index|cannot open url|could not resolve|failed to connect|timed out'

# ... and when it is fetched but cannot be built or loaded. Both lists
# are matched case-insensitively. "namespace load failed" is the
# non-transactional install's own signature (measured, Lynx631
# 2026-12-10: "package or namespace load failed for 'data.table' in
# dyn.load(...)" - a directory renv counts installed forever).
MAGPIE_GATE_BUILD='compilation failed|configuration failed|non-zero exit status|namespace load failed'

# The subset that names ONE package build that did not make it: exactly one
# line per failing package. More than one of these means more than one build
# failed, which is what decides the last-failure excerpt below.
MAGPIE_GATE_BUILD_FAIL='(compilation|configuration) failed for package'

# Packages the readiness probe loads and the unloadable-prune allow
# list (I21): the entry packages of the default run, plus every package
# a measured run could not install or load (Lynx631: fixDeps failed on
# the seven, the run itself died loading data.table). Probe and prune
# must agree on this exact set.
MAGPIE_GATE_PROBE_PKGS="lucode2 gms luplot luscale m4fsdp madrat magpie4 mrcommons remulator data.table"

# Bounded repeat repair (I22): repairs per gate cycle, and the seconds
# the cycle may take on top of the cap. Three because the measured
# machine cleared five failing compiles across exactly that many
# persistent passes, and every later rerun changed less; the budget
# starts below two announced passes' worth of the promised "10-30 min"
# so the loop, not a hung single pass, is what the budget guards.
MAGPIE_GATE_MAX_PASSES="${MAGPIE_GATE_MAX_PASSES:-3}"
MAGPIE_GATE_TIME_BUDGET="${MAGPIE_GATE_TIME_BUDGET:-2400}"

# The lines of one child-log section (a pass's phase window) that name
# packages: magpie_gate_load_left = still unloadable after the pass's
# repair (what the probe reported), magpie_gate_install_failed = what
# the repair could not install. Both return sorted unique names - the
# sets the repeat loop compares between passes (I22).
magpie_gate_section() {
  awk -v want="--- gate pass $1 / $2 ---" \
    '/^--- gate pass [0-9]+ \/ (probe|repair|reprobe) ---$/ { on = ($0 == want); next } on { print }' \
    "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null
}

magpie_gate_load_left() {
  magpie_gate_section "$1" "${2:-reprobe}" \
    | sed -n 's/^\[MAGPIE-GATE-UNLOADABLE\] \([^ ]*\).*/\1/p' | sort -u
}

magpie_gate_install_failed() {
  {
    magpie_gate_section "$1" repair \
      | grep -Eio "failed for package '[^']+'|installation of package '[^']+'" \
      | sed "s/.*'\([^']*\)'.*/\1/"
    magpie_gate_section "$1" repair \
      | sed -n 's/^- \[\([^]]*\)\]:.*/\1/p'
  } | sort -u
}

magpie_gate_set_size() {
  printf '%s\n' "$1" | grep -c . || true
}

magpie_gate_left_names() {
  magpie_gate_load_left "$1" | tr '\n' ' ' | sed 's/ $//'
}

# The few lines of this gate call that say why the library is still not
# ready ("" when the child log names no reason). A positional tail cannot
# pick them: they sit in a flood of download lines, and renv's own summary
# is not the last thing it prints. Capped hard - the failure post has a
# byte budget, and these lines compete with the log tail in it.
magpie_gate_detail() {
  if [ ! -s "$MAGPIE_GATE_CHILD_LOG" ]; then
    return 0
  fi
  grep -Ei "$MAGPIE_GATE_NET|$MAGPIE_GATE_BUILD" "$MAGPIE_GATE_CHILD_LOG" \
    2>/dev/null | tail -n 5 | cut -c 1-200
}

# Masks the student home folder in a posted log line: the post must not
# carry more about the machine than it already does.
magpie_gate_redact() {
  sed -e 's|/Users/[^/ ]*|/Users/<user>|g' -e 's|/home/[^/ ]*|/home/<user>|g' \
    | cut -c 1-200
}

# Up to $2 lines of the child log ending at line $1, masked and capped.
magpie_gate_excerpt_window() {
  from=$(($1 - $2))
  if [ "$from" -lt 1 ]; then
    from=1
  fi
  sed -n "${from},$1p" "$MAGPIE_GATE_CHILD_LOG" | magpie_gate_redact
}

# The compiler's reason sits ABOVE the summary lines the detail picks
# (I22), so the post additionally carries a bounded excerpt around the
# FIRST failing build in this cycle's child log: up to 15 lines before
# that line, included, cut to 200 columns like every other posted line.
# When MORE than one build failed, a shorter block ending at the LAST
# failing build comes first: the measured old-R mac (bench-macos-26-22-
# i22g431) explained its four failures 200 lines below the first one, and
# the 3200-byte post budget spends itself on the decisive text before the
# older one. The whole excerpt is capped so both blocks and the facts
# around them stay inside that budget.
magpie_gate_build_excerpt() {
  if [ ! -s "$MAGPIE_GATE_CHILD_LOG" ]; then
    return 0
  fi
  n=$(grep -nEi -m 1 "$MAGPIE_GATE_BUILD" "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null \
    | head -n 1 | cut -d: -f1)
  case "$n" in
    ''|*[!0-9]*) return 0 ;;
  esac
  nfirst=$(grep -nEi -m 1 "$MAGPIE_GATE_BUILD_FAIL" "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null \
    | head -n 1 | cut -d: -f1)
  nlast=$(grep -nEi "$MAGPIE_GATE_BUILD_FAIL" "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null \
    | tail -n 1 | cut -d: -f1)
  {
    if [ -n "$nlast" ] && [ -n "$nfirst" ] && [ "$nlast" != "$nfirst" ]; then
      printf -- '--- last failing build ---\n'
      magpie_gate_excerpt_window "$nlast" 12
    fi
    magpie_gate_excerpt_window "$n" 15
  } | head -c 1800
}

# One machine fact for a gate post: fixed label, capped, and NO line at
# all when the tool behind it answered nothing - a fact that could not be
# read says nothing rather than posting an empty label. A post is text a
# human reads, so only a named tool's answer (plus the distro label the
# System line already uses) goes in one - never the contents of a course
# or student file, because those hold the GAMS licence.
magpie_fact() {
  val=${2# }
  if [ -n "$val" ]; then
    printf 'gate %s: %s\n' "$1" "$val" | LC_ALL=C cut -c 1-200
  fi
  return 0
}

# The -dev/build packages R packages compile against (the subset of the
# apt list of 6.3 the measured I22 failures need): which of them are
# MISSING is the fact a Linux build failure is read against.
MAGPIE_GATE_DEV_PKGS="libxml2-dev libcurl4-openssl-dev libssl-dev libfontconfig1-dev libfreetype-dev libpng-dev libjpeg-dev libtiff5-dev libudunits2-dev libgdal-dev gfortran"

# Linux fact: that list, split into present and missing. No answer from
# dpkg-query at all (not installed, or it failed) prints nothing: a
# silent query must never read as "everything is missing".
magpie_gate_dev_facts() {
  if ! command -v dpkg-query >/dev/null 2>&1; then
    return 0
  fi
  # shellcheck disable=SC2086  # fixed constant list: package names only.
  have=$(dpkg-query -W -f='${Package}\n' $MAGPIE_GATE_DEV_PKGS 2>/dev/null)
  if [ -z "$have" ]; then
    return 0
  fi
  found=""
  miss=""
  # shellcheck disable=SC2086
  for pkg in $MAGPIE_GATE_DEV_PKGS; do
    if printf '%s\n' "$have" | grep -qxF -- "$pkg"; then
      found="$found $pkg"
    else
      miss="$miss $pkg"
    fi
  done
  magpie_fact dev "$found"
  magpie_fact dev-missing "$miss"
  return 0
}

# Does the sandbox profile the gate runs under name R's config folder? When it
# does not, every sandboxed R dies before it can say why, and the student sees
# the same verdict as a dead feed - so a gate post states it (I23). unknown =
# no profile file to read yet.
magpie_r_etc_granted() {
  prof="$HOME/.config/nono/profiles/magpie-profile.json"
  if [ ! -f "$prof" ]; then
    printf 'unknown\n'
    return 0
  fi
  if grep -qF "\"$MAGPIE_R_ETC_DIR\"" "$prof"; then
    printf 'yes\n'
  else
    printf 'no\n'
  fi
  return 0
}

# Machine facts for a GATE post (I22): a compiler error means nothing to
# the reader without the machine it happened on. The facts are the OS
# release; on macOS the SDK xcrun resolves plus the Command Line Tools
# version, on Linux the -dev inventory above; then R's own version, the
# repositories it would fetch from, whether it resolves BINARIES or
# SOURCE (the I22 question: an old macOS R pulls much older package
# versions from an old contrib tree), and the renv that manages the
# library. All of it in the ORDINARY parent shell, never inside a
# sandboxed child, so no new profile grant is needed and the profile
# schema is NOT bumped. Tools: sw_vers / the os-release label (as the
# fail post's System line already uses), xcrun, pkgutil, dpkg-query, one
# --vanilla Rscript (no project .Rprofile, so no renv bootstrap).
magpie_gate_facts() {
  magpie_fact os "$(magpie_sys_string)"
  if [ "${MAGPIE_OS:-}" = "darwin" ]; then
    magpie_fact sdk "$(xcrun --show-sdk-path 2>/dev/null | head -n 1)"
    magpie_fact clt "$(pkgutil --pkg-info=com.apple.pkg.CLTools_Executables 2>/dev/null \
      | sed -n 's/^version: //p' | head -n 1)"
  else
    magpie_gate_dev_facts
  fi
  # only meaningful where R keeps its config outside its home (I23)
  if [ -d "$MAGPIE_R_ETC_DIR" ]; then
    magpie_fact sandbox-r-etc "$(magpie_r_etc_granted)"
  fi
  rout=$(Rscript --vanilla -e 'rver <- tryCatch(R.version.string, error = function(e) "")
ptype <- tryCatch(getOption("pkgType"), error = function(e) "")
repos <- tryCatch({ r <- unname(getOption("repos")); paste(r[nzchar(r) & !grepl("@CRAN@", r)], collapse = " ") }, error = function(e) "")
renvv <- tryCatch(if (nzchar(system.file(package = "renv"))) as.character(packageVersion("renv")) else "", error = function(e) "")
cat(rver, ptype, repos, renvv, sep = "\n")' 2>/dev/null) || rout=""
  magpie_fact r "$(printf '%s\n' "$rout" | sed -n '1p')"
  magpie_fact pkgtype "$(printf '%s\n' "$rout" | sed -n '2p')"
  magpie_fact repos "$(printf '%s\n' "$rout" | sed -n '3p')"
  magpie_fact renv "$(printf '%s\n' "$rout" | sed -n '4p')"
  return 0
}

# The names THIS pass turned from unloadable to loadable (the packages
# its own probe printed that its re-probe no longer does), posted once
# with this machine's facts (I22). Until now only a gate that FAILED
# posted anything at all, so a machine that healed left no trace of what
# had been broken (measured: Eagle178, 2026-12-14 - healed, posted
# nothing, then died of another cause minutes later). magpie_report
# cannot fail, and nothing here is on the gate's decision path.
magpie_gate_post_repair() {
  before=$(magpie_gate_load_left "$1" probe)
  after=$(magpie_gate_load_left "$1" reprobe)
  if [ -z "$before" ]; then
    return 0
  fi
  repaired=""
  # shellcheck disable=SC2086  # one name per line, each a single token.
  for name in $before; do
    if ! printf '%s\n' "$after" | grep -qxF -- "$name"; then
      repaired="$repaired $name"
    fi
  done
  repaired=${repaired# }
  if [ -z "$repaired" ]; then
    return 0
  fi
  magpie_log "gate: repair pass $1 repaired: $repaired"
  facts=$(magpie_gate_facts)
  post="setup: WARNING R library repaired (pass $1): $repaired"
  if [ -n "$facts" ]; then
    post="$post
--- gate machine facts ---
$facts"
  fi
  magpie_report "$post"
  return 0
}

# Did the repository the repair tried answer OUTSIDE the sandbox? 0 = yes
# (the connection is not the problem), 1 = it did not answer, or the child
# log named no address to ask. Logged either way: the reader of the log has
# to see which branch the verdict took.
magpie_repo_answers() {
  repo=$(printf '%s\n' "$1" | grep -Eo "https?://[^'\" ]+" | head -n 1)
  if [ -z "$repo" ]; then
    return 1
  fi
  if curl -m 10 -s -o /dev/null "$repo"; then
    magpie_log "gate: repository $repo answers outside the sandbox - not a connection failure"
    return 0
  fi
  magpie_log "gate: repository $repo unreachable from this computer"
  return 1
}

# One gate call has failed: read its child log once and keep the lines that
# say why, plus the verdict for the caller to fail the step with. Honest
# about WHICH failure this is (I18): "R library incomplete" was one guess
# for three different causes. A repository no download reached is a
# connection the student can fix - but inside the sandbox a blocked path
# reads the same as a dead link, so the same address is asked again
# unsandboxed and only a no ends there. Globals, never command
# substitutions: magpie_fail reads the detail later in this same shell.
magpie_gate_read() {
  MAGPIE_GATE_DETAIL=$(magpie_gate_detail)
  MAGPIE_GATE_EXCERPT=$(magpie_gate_build_excerpt)
  # I22: what kind of machine this is, collected here (parent shell, one
  # pass) so the post that follows can carry it without asking again.
  MAGPIE_GATE_FACTS=$(magpie_gate_facts)
  MAGPIE_GATE_VERDICT="course R feed unreachable / R library incomplete - tell the TA"
  netline=""
  if [ -s "$MAGPIE_GATE_CHILD_LOG" ]; then
    netline=$(grep -Ei "$MAGPIE_GATE_NET" "$MAGPIE_GATE_CHILD_LOG" 2>/dev/null \
      | head -n 5)
  fi
  if [ -n "$netline" ] && ! magpie_repo_answers "$netline"; then
    MAGPIE_GATE_VERDICT="R package repository not reachable from this computer - check the internet connection and try again"
  fi
  # I20: macOS with an R below the pin appends the old-R advice to
  # whichever verdict was picked - ALWAYS as a trailing line, so the
  # existing verdict stays the leading line that triage grouping and
  # the I22 tag key on.
  MAGPIE_R_OLD_LINE=$(magpie_r_old_line)
  if [ -n "$MAGPIE_R_OLD_LINE" ]; then
    MAGPIE_GATE_VERDICT="$MAGPIE_GATE_VERDICT
$MAGPIE_R_OLD_LINE"
  fi
}

# PATH for the sandboxed solve and the readiness probe: tex bin and
# the gams folder the checks probed, in front of the login PATH. The
# check-only gate child keeps its own texbin PATH (students unchanged).
magpie_run_path() {
  runpath=$PATH
  texbin=$(magpie_texbin)
  if [ -n "$texbin" ]; then
    runpath="$texbin:$runpath"
  fi
  gamsrun=$(magpie_gams_sysdir 2>/dev/null) || gamsrun=""
  if [ -n "$gamsrun" ]; then
    runpath="$gamsrun:$runpath"
  fi
  printf '%s\n' "$runpath"
}

# One full default run inside the course sandbox. Before it: the
# readiness gate, so the hour is only announced over a library proven
# to load. start.R swallows run errors, so a NEW complete run folder
# decides, not the exit code - with THREE sanctioned signatures that
# earn exactly one retry each: "Please restart R" (the piped y let
# the update stop a loaded namespace AFTER the renv writes landed,
# spec 6.10), the loadNamespace/getLine crash frame (the run broke
# a library the gate had just proven - the gate runs once more before
# that retry), and a damaged package download named in THIS attempt's
# run renv log (I17: the cache entry is cleared, then the retry
# re-downloads it). Any other non-zero exit is a real failure -> straight
# to the verdict, no second pass. The child output streams through
# tee into a work-dir child log (still exactly once in the run log,
# nothing on screen), so the signatures are greppable without
# log-offset arithmetic. The renv signature is the exception: it never
# reaches the console, so that branch reads the run folder's log instead.
# A child the machine SIGKILLed (rc 137, I14) earns no retry: the exit
# code is logged, the verdict names the memory kill, and a work-dir
# marker makes the NEXT run warn before promising an hour.
magpie_step_full_run() {
  marker="$MAGPIE_SETUP_DIR/.setup-fullrun-ok"
  if [ -n "${MAGPIE_SOLVE_UNTESTED:-}" ]; then
    # The licence, not the flag, keeps the solve away: the free demo
    # licence cannot run the course model. What this machine can still
    # prove is that start.R's entry packages load in the sandbox, so the
    # readiness gate runs - same announce, same bounded repair passes,
    # same failure -
    # and the hour is never promised.
    magpie_say "No course licence: the solve is not tested - checking the R libraries instead"
    magpie_report "setup: full run not tested (course licence absent)"
    if ! magpie_r_library_gate "$(magpie_run_path)"; then
      magpie_gate_read
      if [ "${MAGPIE_PASS:-1}" = "2" ]; then
        magpie_say_old_r_howto
      fi
      magpie_step_failed "$MAGPIE_GATE_VERDICT"
    fi
    return 0
  fi
  if [ "${MAGPIE_FULL_RUN:-1}" = "0" ]; then
    magpie_say "Full run skipped (MAGPIE_FULL_RUN=0) - run it yourself: cd ~/magpie, then Rscript start.R"
    magpie_report "setup: full run skipped (MAGPIE_FULL_RUN=0)"
    return 0
  fi
  fullrel=$(magpie_fullrel)
  if [ -n "$fullrel" ] && magpie_full_run_complete "$HOME/magpie/$fullrel"; then
    magpie_log "full run: marker verified ($fullrel)"
    return 0
  fi
  # I14: a previous full run the machine SIGKILLed (out of memory).
  # Advise before the hour is promised - a marker-satisfied green above
  # never reaches this line. rm consumes the marker: exactly one
  # warning per kill.
  killed="$MAGPIE_SETUP_DIR/.setup-fullrun-killed"
  if [ -f "$killed" ]; then
    magpie_say "The previous full run was killed (out of memory) - close other programs before this run; on WSL the memory comes from Windows, so free it there"
    magpie_report "setup: WARNING previous run killed (memory)"
    rm -f "$killed"
  fi
  runpath=$(magpie_run_path)
  # Honest verdict before the hour is announced (I11): a library that
  # cannot load start.R's entry packages is a feed/library problem,
  # not a model problem. A transient feed outage gets the standard retry
  # pass (pass 2 skips the done steps through their markers, so it costs
  # one more gate run); the gate below this run is already a retry, so
  # it fails straight through.
  if ! magpie_r_library_gate "$runpath"; then
    magpie_gate_read
    if [ "${MAGPIE_PASS:-1}" = "2" ]; then
      magpie_say_old_r_howto
    fi
    magpie_step_failed "$MAGPIE_GATE_VERDICT"
  fi
  magpie_say "[$(magpie_now)] - full magpie run, about an hour, keep the laptop plugged in and awake"
  magpie_report "setup: full run start"
  before=$(magpie_latest_full_run)
  beforeany=$(magpie_latest_run_any)
  childlog="$MAGPIE_SETUP_DIR/.setup-fullrun-child.log"
  magpie_full_run_body "$runpath" 2>&1 | tee "$childlog"
  rc=${PIPESTATUS[0]}
  if [ "$rc" -ne 0 ] && grep -q 'Please restart R' "$childlog"; then
    magpie_log "full run: R stopped after updating loaded packages - one fresh R session"
    magpie_say "[$(magpie_now)] - package update restarted R, model run starts now (still about an hour)"
    magpie_full_run_body "$runpath" 2>&1 | tee "$childlog"
    rc=${PIPESTATUS[0]}
  elif [ "$rc" -ne 0 ] && grep -q loadNamespace "$childlog" \
    && grep -q getLine "$childlog"; then
    # Crash frame: a getLine prompt died on a missing namespace. Only
    # the frame names are greppable - the message text is localized
    # (observed in German). The gate proved gms loads before the run,
    # so the run itself broke the library: gate once more (its probe
    # is cheap; its repairs stay bounded like every other gate cycle)
    # before the one retry.
    magpie_log "full run: loadNamespace/getLine crash - library gate before one retry"
    if ! magpie_r_library_gate "$runpath"; then
      magpie_gate_read
      # This call ends the run on any pass - howto first (I20).
      magpie_say_old_r_howto
      magpie_fail "$MAGPIE_GATE_VERDICT"
    fi
    magpie_full_run_body "$runpath" 2>&1 | tee "$childlog"
    rc=${PIPESTATUS[0]}
  elif [ "$rc" -ne 0 ] && magpie_run_renv_damaged "$beforeany"; then
    # I17: renv accepted a truncated archive. The cache entry never
    # heals by itself, so clearing it is the only repair that can work;
    # the retry re-downloads exactly what was damaged.
    magpie_sweep_damaged_downloads
    magpie_log "full run: damaged package download in the renv cache - cleared, one retry"
    magpie_full_run_body "$runpath" 2>&1 | tee "$childlog"
    rc=${PIPESTATUS[0]}
  fi
  magpie_log "full run: child exit rc=$rc"
  if [ "$rc" -ne 0 ]; then
    if [ "$rc" = 137 ] || tail -n 5 "$childlog" | grep -q Killed; then
      # I14: the machine SIGKILLed the child - out of memory. Nothing
      # here repairs that, so it stays out of the retry branches above
      # (an OOM never heals in seconds and a retry costs another hour).
      # The marker lets the next run warn before promising an hour.
      printf 'rc=%s %s\n' "$rc" "$(date '+%Y-%m-%d %H:%M:%S')" > "$MAGPIE_SETUP_DIR/.setup-fullrun-killed"
      magpie_fail "full magpie run was killed (out of memory) - close other programs and rerun this file"
    fi
    magpie_fail "full magpie run (check the run folder under ~/magpie)"
  fi
  after=$(magpie_latest_full_run)
  if [ -z "$after" ] || [ "$after" = "$before" ]; then
    magpie_fail "full magpie run (check the run folder under ~/magpie)"
  fi
  printf 'output/%s\n' "$after" > "$marker"
  magpie_log "full run: wrote marker output/$after"
  magpie_say "OK: full magpie run finished (output/$after)"
  magpie_report "setup: full run finished"
}

# An older copy of this file wrote an "AI help" block next to the log
# (setup-help.txt, and setup-help-profile.json for a rejected profile).
# Nothing writes them any more; the legacy sweep at entry removes both
# from ~/magpie on every normal run, so no stale FAIL block can
# confuse a machine that has since passed every check.

# The very last thing on screen. The old NEXT STEPS block is gone - the
# course page has it, and a run that worked should end in a verdict a
# student recognises at a glance instead of four instruction lines. =
# bars, never # bars: nothing else in the output uses them, so the
# verdict stays the only banner on a successful run.
magpie_print_verdict() {
  fullrel=$(magpie_fullrel)
  runline="$fullrel"
  claim=" SETUP COMPLETE - MAgPIE is installed, checked and working"
  if [ -n "${MAGPIE_SOLVE_UNTESTED:-}" ]; then
    # Nothing solved here: the claim has to say so, or the next reader
    # takes a licence-free machine for a working course install.
    claim=" SETUP COMPLETE - installed and checked, solve NOT tested"
    runline="solve untested (course licence absent)"
  elif [ -z "$runline" ]; then
    if [ "${MAGPIE_FULL_RUN:-1}" = "0" ]; then
      runline="skipped (MAGPIE_FULL_RUN=0)"
    else
      runline="see above"
    fi
  fi
  magpie_say ""
  magpie_say "============================================================"
  magpie_say "$claim"
  magpie_say "   checks: no FAIL   sandbox: ok   default run: $runline"
  magpie_say "============================================================"
}

# ---------------- main ----------------

# All course-script state lives in the work dir ~/setup-magpie (same
# filenames as magpie-opencode.sh); ~/magpie holds only the clone and
# what the repo itself writes there.
# .setup-finished belongs to magpie-opencode.sh - never written here.
magpie_setup_path() {
  if [ "$(id -u)" = "0" ]; then
    magpie_fail "do not run as root - run: bash setup-magpie.sh"
  fi
  magpie_require_pins
  magpie_check_disk
  # Placeholder check runs early: the warning reaches the feed before
  # the long installs, not at the end.
  magpie_licence_available || true
  magpie_take_lock

  # Password once, FIRST: no long install ever starts with an
  # unanswered prompt going silent right behind it. The sudo -n guard
  # only exists so the echo never shows when nothing was asked.
  if ! sudo -n true 2>/dev/null; then
    magpie_sudo_warm
    magpie_say "OK: password accepted - please wait"
  fi

  magpie_step_os_base
  magpie_install_opencode
  magpie_install_nono
  if ! magpie_write_opencode_config; then
    magpie_step_failed "opencode config"
  fi
  magpie_register_hu_key
  if ! magpie_register_caches; then
    magpie_step_failed "cache folders"
  fi

  magpie_step_course_tools
  magpie_step_tinytex

  magpie_install_gams
  magpie_register_gams
  magpie_install_licence || true
  # Last step that may need sudo is done: stop refreshing and cool the
  # cached credential already here (the gate + full run follow).
  magpie_stop_keepalive

  magpie_pull_nono_profile
  magpie_step_magpie_profile
  magpie_clone_magpie

  # I16 SDK pin (6.9): macOS-only, before the first process that could
  # compile (the checks' R probe here, every sandboxed child after).
  magpie_mac_pin_sdk

  # Reproducible-failure model: any check FAIL ends the run with the
  # failure verdict - the old "continue after FAIL" is gone.
  if ! magpie_run_checks; then
    magpie_fail "checks" "$MAGPIE_CHECK_RESULTS"
  fi

  # No warm sudo credential may exist while a sandboxed child runs
  # (gate + full run).
  magpie_stop_keepalive
  if ! magpie_sandbox_gate; then
    magpie_step_failed "sandbox gate"
  fi

  magpie_step_full_run
  magpie_print_verdict
  magpie_report "setup: run finished"
  # The log's last line is the verdict too: `tail -n 1 setup-log.txt`
  # has to settle "did it work?" without reading the whole file.
  fullrel=$(magpie_fullrel)
  if [ -n "${MAGPIE_SOLVE_UNTESTED:-}" ]; then
    magpie_log "SETUP COMPLETE - all checks passed, solve NOT tested (course licence absent)"
  elif [ -n "$fullrel" ]; then
    magpie_log "SETUP COMPLETE - all checks passed, full run $fullrel"
  else
    magpie_log "SETUP COMPLETE - all checks passed, full run skipped (MAGPIE_FULL_RUN=0)"
  fi
  exit 0
}

magpie_main() {
  # Flags, in any order: --check-only is the sandbox gate child,
  # --no-course-licence declares a machine without the course gamslice.
  for magpie_flag in "$@"; do
    case $magpie_flag in
      --check-only) MAGPIE_CHECK_ONLY=1 ;;
      --no-course-licence) MAGPIE_NO_COURSE_LICENCE=1 ;;
    esac
  done
  export MAGPIE_NO_COURSE_LICENCE
  case "$(uname)" in
    Darwin)
      MAGPIE_OS=darwin
      MAGPIE_RC="$HOME/.zshrc"
      ;;
    Linux)
      MAGPIE_OS=linux
      MAGPIE_RC="$HOME/.bashrc"
      ;;
    *)
      MAGPIE_OS=unknown
      MAGPIE_RC="$HOME/.profile"
      magpie_fail "unsupported OS: $(uname) - this file is for macOS and WSL Ubuntu"
      ;;
  esac
  export HU_API_KEY="${HU_API_KEY:-required-but-not-used}"

  # Sandbox gate child: greet + checks only. No lock, no sudo, no tee,
  # no installs - recursion-proof. Exit code = checks result.
  if [ -n "${MAGPIE_CHECK_ONLY:-}" ]; then
    magpie_greet
    if magpie_run_checks; then
      exit 0
    fi
    exit 1
  fi

  magpie_greet
  magpie_report "setup: start"
  magpie_setup_path
}

# Resolve this file's absolute path, for the fresh-process pass 2.
magpie_entry() {
  # Feed fingerprint of this build (teacher fill-ins masked - see
  # magpie_setup_version): the agent maps hash -> build across every
  # distributed copy. Unknown hash = truncated or edited download.
  MAGPIE_SETUP_VERSION=$(magpie_setup_version "$0")
  MAGPIE_SETUP_VERSION=${MAGPIE_SETUP_VERSION:-unknown}
  if [ "${1:-}" = "--script-hash" ]; then
    # Print this build's feed hash and leave: no log, no handle, no
    # lock, no feed, no relocation. Teachers record it per build; an
    # agent reads it off any student copy, filled or not.
    if [ "$MAGPIE_SETUP_VERSION" = unknown ]; then
      exit 1
    fi
    printf '%s\n' "$MAGPIE_SETUP_VERSION"
    exit 0
  fi
  # Name the artifact this run came from, captured before the 9P
  # relocation - its copy is always named setup-magpie.sh and would
  # hide the invoked name. Exported: the pass-2 re-exec inherits it,
  # the nono children get it spelled into their env lists; an
  # inherited value is kept, not overwritten.
  if [ -z "${MAGPIE_REPORT_FILE:-}" ]; then
    MAGPIE_REPORT_FILE=$(basename -- "$0")
  fi
  export MAGPIE_REPORT_FILE
  MAGPIE_SELF=""
  if [ -f "$0" ]; then
    # shellcheck disable=SC1007  # CDPATH= applies to cd only, not an assignment.
    dir=$(CDPATH= cd -- "$(dirname -- "$0")" 2>/dev/null && pwd)
    if [ -n "$dir" ]; then
      MAGPIE_SELF="$dir/$(basename -- "$0")"
    fi
  fi
  magpie_arm_traps
  check_only="${MAGPIE_CHECK_ONLY:-}"
  for magpie_flag in "$@"; do
    case $magpie_flag in
      --check-only) check_only=1 ;;
    esac
  done
  if [ -n "$check_only" ]; then
    # Sandbox gate child: a denied write must not abort - the checks
    # report what the sandbox lets them see. No log file, no
    # directories: the gate already cds into ~/magpie, and the child
    # needs neither dir (the work dir is invisible to the sandbox by
    # design - no sweep, no mkdir here).
    magpie_main ${1+"$@"}
  else
    if ! mkdir -p "$MAGPIE_SETUP_DIR" 2>/dev/null; then
      magpie_fail "cannot create ~/setup-magpie - check disk space and folder rights"
    fi
    # Move state an older script version left in ~/magpie out of the
    # clone's folder, then drop the junk names (best-effort, silent).
    magpie_sweep_legacy
    # Windows-drive invocation -> native copy for sandboxed steps
    # (log-only: the student never sees a 9P note).
    magpie_native_self_copy >> "$MAGPIE_SETUP_DIR/setup-log.txt" 2>&1
    magpie_main ${1+"$@"} >> "$MAGPIE_SETUP_DIR/setup-log.txt" 2>&1
  fi
}

if [ -z "${MAGPIE_SOURCED:-}" ]; then
  exec 4>&1
  magpie_entry ${1+"$@"}
fi
