#!/usr/bin/env bash
# Lifecycle nudges, run by runners on schedule (.dagu/workflows/lifecycle-nudge-*.yaml)
# and by hand from .github/workflows/lifecycle-nudge.yml.
#
#   lifecycle-nudge.sh enroll   Thursdays: quota-cycle-renewal every week (its eligible
#                               window per contact is ~5-7 days, so monthly misses most
#                               billing days); credits-expiring, insider-nudge and
#                               setup-nudge in week 1 only, matching the send calendar.
#                               Tier order keeps one sequence per contact per run.
#   lifecycle-nudge.sh cancel   Wednesday of week 1, the day before enroll: cancel any
#                               active enrollment whose contact no longer qualifies.
#
#   FORCE=1     run the week-1 part regardless of the date
#   DRY_RUN=1   print who would be enrolled or cancelled, post nothing
#
# Real runs by default: a scheduled run has no inputs, and a dry default would mean the
# automation silently never sends while every run shows green.

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
. .github/scripts/lib.sh

nudge() { node .github/scripts/lifecycle-nudge.mjs "$@"; }

case "${1:-}" in
    enroll)
        nudge enroll --only=quota-cycle-renewal
        only_on "week 1"
        nudge enroll --only=credits-expiring,insider-nudge,setup-nudge
        ;;
    cancel)
        only_on "week 1"
        # One after the other, each failure isolated from the other nudge's.
        failed=0
        for n in insider-nudge setup-nudge; do
            nudge cancel --nudge="$n" || { log "$n: cancel check failed"; failed=1; }
        done
        exit "$failed"
        ;;
    *) log "usage: lifecycle-nudge.sh enroll|cancel"; exit 2 ;;
esac
