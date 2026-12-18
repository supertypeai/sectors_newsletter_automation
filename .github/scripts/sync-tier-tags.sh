#!/usr/bin/env bash
# Sync mailroom's STANDARD/INSIDER segments with the real Sectors tier on the Wednesday of
# week 2, the day before the week-2 Thursday sends that target them. Run by runners on
# schedule (.dagu/workflows/sync-tier-tags.yaml) and by hand from
# .github/workflows/sync-tier-tags.yml.
#
#   FORCE=1     run regardless of the date
#   DRY_RUN=1   print the computed diff, post nothing
#
# A real sync by default, for the same reason as lifecycle-nudge.sh.

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
. .github/scripts/lib.sh

only_on "week 2"
node .github/scripts/sync-tier-tags.mjs
