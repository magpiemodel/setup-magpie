#!/usr/bin/env bash
# Runs both offline harnesses with their sections spread over parallel
# workers. A section (the "sec" block a harness prints) is the smallest
# unit a harness can skip, so it is the unit of work here too: every
# worker is one harness process running its assigned sections through
# MAGPIE_TEST_ONLY_FILE, each in its own MAGPIE_TEST_RUNROOT.
#
#   bash tests/test-all.sh                 # both suites, all sections
#   bash tests/test-all.sh -j 4            # fewer workers
#   bash tests/test-all.sh --only lock     # one section (name or part)
#   bash tests/test-all.sh --sequential    # one process per suite
#
# Workers never exceed the available cores, and never exceed 8.
set -u
umask 077

HERE=$(cd "$(dirname "$0")" && pwd)
SUITES="$HERE/test-setup-magpie.sh $HERE/test-magpie-opencode.sh"
OUT="$HERE/../.tmp/testall"
JOBS=0
ONLYES=""
SEQ=0

while [ "$#" -gt 0 ]; do
  case $1 in
    -j) JOBS=$2; shift 2 ;;
    --only) ONLYES="$ONLYES$2"$'\n'; shift 2 ;;
    --sequential) SEQ=1; shift ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

# Cap: never more workers than cores (nproc follows the cpu affinity),
# never more than 8 - the scratch is on GPFS, where more churn than that
# stops paying off.
cores=$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 1)
case $cores in
  '' | *[!0-9]*) cores=1 ;;
esac
if [ "$JOBS" -eq 0 ] || [ "$JOBS" -gt "$cores" ]; then
  JOBS=$cores
fi
if [ "$JOBS" -gt 8 ]; then
  JOBS=8
fi
if [ "$JOBS" -lt 1 ]; then
  JOBS=1
fi
if [ "$SEQ" = 1 ]; then
  JOBS=1
fi

# Old scratch out of the way by rename, swept detached (GPFS deletes
# cost seconds and the harnesses do the same for their own trees).
if [ -e "$OUT" ]; then
  mv "$OUT" "$OUT.old.$$"
  ( rm -rf "$OUT.old.$$" >/dev/null 2>&1 & )
fi
mkdir -p "$OUT"

# Sections of one suite with a cost proxy: the scenario calls inside
# them dominate the runtime. Prints "<weight>\t<name>".
sections_of() {
  awk '
    /^sec "/ {
      if (name != "") printf "%d\t%s\n", weight, name
      name = $0
      sub(/^sec "/, "", name)
      sub(/"$/, "", name)
      weight = 0
      next
    }
    /^new_env$/ || /^run_fn/ || /^run_e2e/ { weight++ }
    END { if (name != "") printf "%d\t%s\n", weight, name }
  ' "$1"
}

# Hand the sections to the workers: heaviest first, each to the least
# loaded worker, so the workers finish at a similar time.
pack() {
  sort -t "$TAB" -k1,1nr "$1" | awk -F "$TAB" -v jobs="$JOBS" -v out="$2" '
    BEGIN { for (i = 1; i <= jobs; i++) load[i] = 0 }
    {
      best = 1
      for (i = 2; i <= jobs; i++) if (load[i] < load[best]) best = i
      print $2 >> (out "." best)
      load[best] += $1
    }
  '
  i=1
  while [ "$i" -le "$JOBS" ]; do
    [ -e "$2.$i" ] || : > "$2.$i"
    i=$((i + 1))
  done
}

TAB=$(printf '\t')
SEC_TOTAL=0
PIDS=""

for suite in $SUITES; do
  tag=$(basename "$suite" .sh)
  tag=${tag#test-}
  all="$OUT/$tag.sections"
  sections_of "$suite" > "$all"
  if [ -n "$ONLYES" ]; then
    printf '%s' "$ONLYES" > "$OUT/$tag.want"
    # A --only argument is a section name or any part of one.
    awk -F "$TAB" '
      NR == FNR { if (length($0)) want[++n] = $0; next }
      {
        for (i = 1; i <= n; i++)
          if (index($2, want[i])) { print; next }
      }
    ' "$OUT/$tag.want" "$all" > "$OUT/$tag.pick"
    if [ ! -s "$OUT/$tag.pick" ]; then
      echo "no section matches: $(tr '\n' ' ' < "$OUT/$tag.want")" >&2
      echo "sections of $tag: (see $all)" >&2
      exit 2
    fi
    mv "$OUT/$tag.pick" "$all"
  fi
  awk -F "$TAB" 'END { print NR }' "$all" > "$OUT/$tag.count"
  SEC_TOTAL=$((SEC_TOTAL + $(cat "$OUT/$tag.count")))
  pack "$all" "$OUT/$tag.names"
  w=1
  while [ "$w" -le "$JOBS" ]; do
    names="$OUT/$tag.names.$w"
    if [ -s "$names" ]; then
      log="$OUT/$tag.$w.log"
      (
        t0=$SECONDS
        MAGPIE_TEST_ONLY_FILE="$names" \
        MAGPIE_TEST_RUNROOT="$HERE/../.tmp/testrun-$tag.w$w" \
          bash "$suite" > "$log" 2>&1
        printf '%s %s\n' "$?" "$((SECONDS - t0))" > "$log.rc"
      ) &
      PIDS="$PIDS $!"
    fi
    w=$((w + 1))
  done
done

for pid in $PIDS; do
  wait "$pid"
done

PASS_N=0
FAIL_N=0
HOSTS_SKIPPED=0
WORKERS=0
for suite in $SUITES; do
  tag=$(basename "$suite" .sh)
  tag=${tag#test-}
  w=1
  while [ "$w" -le "$JOBS" ]; do
    log="$OUT/$tag.$w.log"
    if [ ! -e "$log" ]; then
      w=$((w + 1))
      continue
    fi
    rc=$(cut -d ' ' -f 1 "$log.rc" 2>/dev/null)
    secs=$(cut -d ' ' -f 2 "$log.rc" 2>/dev/null)
    counts=$(grep -a '^PASS: ' "$log" | tail -1)
    n=$(awk -F "$TAB" 'END { print NR }' "$OUT/$tag.names.$w" 2>/dev/null)
    [ -n "$n" ] || n=0
    WORKERS=$((WORKERS + 1))
    if [ "$rc" = 77 ]; then
      HOSTS_SKIPPED=$((HOSTS_SKIPPED + 1))
      printf '[%s w%d] host not supported - skipped\n' "$tag" "$w"
    else
      p=$(printf '%s\n' "$counts" | awk '{print $2}')
      f=$(printf '%s\n' "$counts" | awk '{print $4}')
      [ -n "$p" ] || p=0
      [ -n "$f" ] || f=0
      PASS_N=$((PASS_N + p))
      FAIL_N=$((FAIL_N + f))
      if [ "$rc" != 0 ] && [ "$f" = 0 ]; then
        f="$f (exit $rc)"
      fi
      printf '[%s w%d] %s sections, PASS %s FAIL %s, %ss\n' \
        "$tag" "$w" "$n" "$p" "$f" "$secs"
    fi
    w=$((w + 1))
  done
done

if [ "$HOSTS_SKIPPED" = "$WORKERS" ] && [ "$WORKERS" -gt 0 ]; then
  echo "harness: Linux x86_64 host with AVX2 required - skipped" >&2
  exit 77
fi

if [ "$FAIL_N" != 0 ]; then
  echo
  grep -ah 'NOT OK' "$OUT"/*.log
fi

# Slowest sections first: the harnesses report each section's own seconds.
echo
echo "slowest sections (full logs in ${OUT#"$HERE"/../}):"
grep -ah '^  -- ' "$OUT"/*.log | sed -E 's/.*, ([0-9]+)s$/\1|&/' \
  | sort -t '|' -k1,1nr | cut -d '|' -f 2- | head -12

printf '\n========================================\n'
printf 'workers: %d of %s cores, sections: %d, %ds\n' \
  "$JOBS" "$cores" "$SEC_TOTAL" "$SECONDS"
printf 'PASS: %d   FAIL: %d\n' "$PASS_N" "$FAIL_N"
[ "$FAIL_N" = 0 ] || exit 1
exit 0
