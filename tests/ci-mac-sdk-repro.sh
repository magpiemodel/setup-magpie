#!/bin/bash
# Reproduce the I16 broken-SDK link failure (macOS 26.6.2 student,
# MacOSX27.0.sdk "tapi error: malformed file ... unknown architecture")
# with the REAL Apple linker on a real Mac, then verify the SDK pin
# (spec 6.9) rescues it. Maintainer tooling, not course material.
#
# Run:  /bin/bash tests/ci-mac-sdk-repro.sh [workdir] [script]
#       (defaults: .tmp/ci-mac-sdk-repro, ./setup-magpie.sh)
# CI:   .github/workflows/mac-sdk-repro.yml (dispatch-only, mac runner).
#
# The runner cannot host Apple's seed MacOSX27.0.sdk, so the broken SDK
# is SIMULATED: the runner's real SDK with its libSystem stubs (.tbd)
# overwritten by binary garbage - same failure class (the toolchain
# cannot link against the newest SDK while an older one still links).
# Fidelity to the exact tapi wording is REPORTED as a note, never
# assumed: the pin triggers on ANY default link failure. This script
# only SOURCES the feed-disabled setup script (MAGPIE_SOURCED=1) -
# nothing installs, nothing uploads, no network.
# Exit: 0 fix verified / 1 a check failed / 2 repro invalid on this
# machine (broken SDK did not break linking even as a full copy) / 3 not a Mac.

set -u

WORK=${1:-.tmp/ci-mac-sdk-repro}
SRC=${2:-setup-magpie.sh}
# shellcheck disable=SC1007  # CDPATH= applies to cd only, not an assignment.
srcdir=$(CDPATH= cd -- "$(dirname -- "$SRC")" 2>/dev/null && pwd) \
  || { echo "cannot find script: $SRC" >&2; exit 1; }
SRC="$srcdir/$(basename -- "$SRC")"
mkdir -p "$WORK" || { echo "cannot create workdir $WORK" >&2; exit 1; }
# shellcheck disable=SC1007  # CDPATH= applies to cd only, not an assignment.
WORK=$(CDPATH= cd -- "$WORK" && pwd)
cd "$WORK" || exit 1

if [ "$(uname -s)" != "Darwin" ]; then
  echo "not a Mac (uname=$(uname -s)) - run on macOS or via mac-sdk-repro.yml" >&2
  exit 3
fi
for tool in clang xcrun rsync; do
  command -v "$tool" >/dev/null 2>&1 \
    || { echo "missing tool: $tool (install the Command Line Tools)" >&2; exit 1; }
done
real_sdk=$(xcrun --show-sdk-path 2>/dev/null) \
  || { echo "xcrun --show-sdk-path failed" >&2; exit 1; }
[ -d "$real_sdk" ] || { echo "no SDK at $real_sdk" >&2; exit 1; }

echo "mac-sdk-repro: bash $BASH_VERSION | macOS $(sw_vers -productVersion 2>/dev/null) | $(clang --version | head -1)"
echo "mac-sdk-repro: real SDK: $real_sdk"
# shellcheck disable=SC2012  # inventory line for humans; names are not parsed.
echo "mac-sdk-repro: installed SDK dirs: $(ls -1 /Library/Developer/CommandLineTools/SDKs 2>/dev/null | tr '\n' ' ')"

cks=0
bad=0
# ck <want> <got> <label>
ck() {
  cks=$((cks + 1))
  if [ "$1" = "$2" ]; then
    echo "ok: $3"
  else
    echo "NOT OK: $3 (want [$1] got [$2])"
    bad=$((bad + 1))
  fi
}

printf 'int main(void){return 0;}\n' > probe.c

# link_try <sdk-or-empty>: link probe.c, rc in link_rc, output in link_out.
link_rc=1
link_out=""
link_try() {
  if [ -n "$1" ]; then
    link_out=$(SDKROOT="$1" cc -o probe-bin probe.c 2>&1)
  else
    link_out=$(env -u SDKROOT cc -o probe-bin probe.c 2>&1)
  fi
  link_rc=$?
  rm -f probe-bin
}

# Garbage .tbd content: random bytes are the strongest malformed claim.
poison_tbds() {
  d="$1/usr/lib"
  mkdir -p "$d"
  for t in libSystem.tbd libSystem.B.tbd; do
    dd if=/dev/urandom of="$d/$t" bs=64 count=4 2>/dev/null \
      || { echo "cannot write $d/$t" >&2; return 1; }
  done
}

SDKS=$WORK/sdks
BROKEN=$SDKS/MacOSX99.0.broken.sdk
GOOD=$SDKS/MacOSX98.0.good.sdk
rm -rf "$SDKS"
mkdir -p "$BROKEN"

# Stage A: minimal fake SDK (SDKSettings.plist + garbage libSystem stubs).
if [ -f "$real_sdk/SDKSettings.plist" ]; then
  cp "$real_sdk/SDKSettings.plist" "$BROKEN/"
fi
poison_tbds "$BROKEN" || exit 1
link_try "$BROKEN"
stage=minimal
if [ "$link_rc" = 0 ]; then
  echo "note: minimal fake SDK still links - retrying with a full SDK copy"
  rsync -a "$real_sdk/" "$BROKEN/" \
    || { echo "rsync of the real SDK failed" >&2; exit 1; }
  poison_tbds "$BROKEN" || exit 1
  link_try "$BROKEN"
  stage=full-copy
  if [ "$link_rc" = 0 ]; then
    echo "repro invalid: even the poisoned full SDK copy links here" >&2
    exit 2
  fi
fi
ck 1 "$link_rc" "broken SDK ($stage) makes the default link fail (I16 repro)"
printf '%s\n' "$link_out" | sed 's/^/    repro-out: /'
if printf '%s\n' "$link_out" | grep -qiE 'tapi|malformed|unknown architecture|libSystem'; then
  echo "note: repro output carries the student's tapi/malformed/libSystem signature"
else
  echo "note: repro fails with DIFFERENT wording than the student's tapi error - the pin triggers on any default link failure, so the fix check stays meaningful"
fi

# The candidate must be one the toolchain ACCEPTS: a symlink into the
# Xcode.app SDK was rejected by clang (exit 72, real-machine r1). Prefer
# a real CLT SDK dir; verify the exact path the pin will probe links,
# and fall back to a full copy.
pick_source_sdk() {
  # shellcheck disable=SC2010,SC2045,SC2046  # fixed name shape; sort -r = newest first.
  for name in $(ls -1 /Library/Developer/CommandLineTools/SDKs 2>/dev/null | grep -E \
    '^MacOSX.*\.sdk$' | sort -r); do
    sdkd="/Library/Developer/CommandLineTools/SDKs/$name"
    if [ ! -L "$sdkd" ]; then
      printf '%s\n' "$sdkd"
      return 0
    fi
  done
  printf '%s\n' "$real_sdk"
}
source_sdk=$(pick_source_sdk)
ln -s "$source_sdk" "$GOOD"
link_try "$GOOD"
if [ "$link_rc" != 0 ]; then
  echo "note: symlinked candidate ($source_sdk) does not link as a path - using a full copy"
  rm -f "$GOOD"
  rsync -a "$source_sdk/" "$GOOD/" \
    || { echo "rsync of the candidate SDK failed" >&2; exit 1; }
  link_try "$GOOD"
  if [ "$link_rc" != 0 ]; then
    echo "repro invalid: no constructible candidate SDK links on this machine" >&2
    exit 2
  fi
fi
ck 0 "$link_rc" "the older candidate SDK links (control)"

# Stage the feed-disabled copy (mac-bench pattern); only ever sourced.
sed 's|^STATUS_URL=.*|STATUS_URL=""|' "$SRC" > magpie-nofeed.sh
grep -q '^STATUS_URL=""$' magpie-nofeed.sh \
  || { echo "feed not disabled in the copy" >&2; exit 1; }

FAKE=$WORK/fake-home
mkdir -p "$FAKE/setup-magpie"

# Fix run: default SDKROOT broken; candidates broken(newer) + good(older).
# shellcheck disable=SC2016  # the single-quoted payload evaluates in the child.
fix_run=$(env -i HOME="$FAKE" PATH="$PATH" TERM="${TERM:-dumb}" \
  MAGPIE_SOURCED=1 MAGPIE_OS=darwin \
  SDKROOT="$BROKEN" MAGPIE_MAC_SDKS_DIR="$SDKS" \
  /bin/bash -c 'exec 4>&1
    . "$1"
    magpie_mac_pin_sdk
    printf "PIN=%s\n" "${MAGPIE_SDK_PIN:-}"
    printf "SDKROOT=%s\n" "${SDKROOT:-}"
    cc -o "$HOME/after-pin" "$PWD/probe.c" 2>&1
    printf "POSTLINK_RC=%s\n" "$?"' _ "$PWD/magpie-nofeed.sh" 2>&1)
fix_rc=$?
printf '%s\n' "$fix_run" | sed 's/^/    fix-run: /'
printf '%s\n' "$fix_run" | grep -q '^POSTLINK_RC=' \
  || { echo "fix run never reached its post-link check (rc=$fix_rc)" >&2; exit 1; }
ck 0 "$fix_rc" "fix run completes"
ck "$GOOD" "$(printf '%s\n' "$fix_run" | sed -n 's/^PIN=//p' | head -1)" \
  "pin adopts the older working SDK (broken newest probed first)"
ck "$GOOD" "$(printf '%s\n' "$fix_run" | sed -n 's/^SDKROOT=//p' | tail -1)" \
  "SDKROOT exported as the adopted SDK"
ck 0 "$(printf '%s\n' "$fix_run" | sed -n 's/^POSTLINK_RC=//p' | head -1)" \
  "linking works again after the pin"
ck 1 "$(printf '%s\n' "$fix_run" | grep -c 'SDK pin: adopted')" "adoption logged"
ck 1 "$(printf '%s\n' "$fix_run" | grep -c 'damaged macOS SDK was bypassed')" \
  "adoption shows the student-visible note"
ck 1 "$(printf '%s\n' "$fix_run" | grep -c 'default toolchain cannot link')" \
  "broken default logged with the probe tail"

# No-rescue run: only the broken SDK installed -> no pin, no abort.
SDKS2=$WORK/sdks-broken-only
rm -rf "$SDKS2"
mkdir -p "$SDKS2"
ln -s "$BROKEN" "$SDKS2/MacOSX99.0.broken.sdk"
# shellcheck disable=SC2016  # the single-quoted payload evaluates in the child.
nr_run=$(env -i HOME="$FAKE" PATH="$PATH" TERM="${TERM:-dumb}" \
  MAGPIE_SOURCED=1 MAGPIE_OS=darwin \
  SDKROOT="$BROKEN" MAGPIE_MAC_SDKS_DIR="$SDKS2" \
  /bin/bash -c 'exec 4>&1
    . "$1"
    magpie_mac_pin_sdk
    printf "PIN=%s\n" "${MAGPIE_SDK_PIN:-}"' _ "$PWD/magpie-nofeed.sh" 2>&1)
nr_rc=$?
printf '%s\n' "$nr_run" | sed 's/^/    no-rescue: /'
ck 0 "$nr_rc" "no-rescue run does not abort"
ck "" "$(printf '%s\n' "$nr_run" | sed -n 's/^PIN=//p' | head -1)" \
  "no-rescue run pins nothing"
ck 1 "$(printf '%s\n' "$nr_run" | grep -c 'no installed SDK links')" \
  "no-rescue run logs loudly"

# Healthy run: default SDK intact -> probe passes, nothing pinned.
# shellcheck disable=SC2016  # the single-quoted payload evaluates in the child.
h_run=$(env -i HOME="$FAKE" PATH="$PATH" TERM="${TERM:-dumb}" \
  MAGPIE_SOURCED=1 MAGPIE_OS=darwin MAGPIE_MAC_SDKS_DIR="$SDKS" \
  /bin/bash -c 'exec 4>&1
    . "$1"
    magpie_mac_pin_sdk
    printf "PIN=%s\n" "${MAGPIE_SDK_PIN:-}"' _ "$PWD/magpie-nofeed.sh" 2>&1)
printf '%s\n' "$h_run" | sed 's/^/    healthy: /'
ck "" "$(printf '%s\n' "$h_run" | sed -n 's/^PIN=//p' | head -1)" \
  "healthy machine gets no pin"
ck 0 "$(printf '%s\n' "$h_run" | grep -c 'damaged macOS SDK')" \
  "healthy machine sees no note"
ck 1 "$(printf '%s\n' "$h_run" | grep -c 'default toolchain links')" \
  "healthy machine logs the passing probe"

rm -rf "$SDKS" "$SDKS2" "$FAKE" probe-bin
echo "mac-sdk-repro: $cks checks, $bad failed"
if [ "$bad" -ne 0 ]; then
  exit 1
fi
exit 0
