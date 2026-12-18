# Shared by the *.sh entry points in this folder. Sourced, not run.
#
# Every date is Asia/Jakarta (WIB), the zone the schedules are written in. GNU date.

log() { echo "$*" >&2; }

today_wib() { TZ=Asia/Jakarta date +%F; }

# Week of the month, Monday to Sunday, for today (WIB). Week 1 is the first week with a
# Monday in the month, or the partial week holding the 1st when the month starts on a
# Tuesday or Wednesday (5+ of its days are in the month). Days before week 1 are 0: they
# belong to the previous month's last week. Every job counts weeks this way, so jobs
# that pair up across days (sync on Wednesday, send on Thursday) always agree.
week_of_month_wib() {
    local day first_dow week
    day=$(TZ=Asia/Jakarta date +%-d)
    first_dow=$(date -d "$(TZ=Asia/Jakarta date +%Y-%m-01)" +%u)
    week=$(( (day + first_dow - 2) / 7 + 1 ))   # counting the week holding the 1st as 1
    if [ "$first_dow" -gt 3 ]; then week=$(( week - 1 )); fi
    echo "$week"
}

# Ends the calling script, successfully, unless today matches; FORCE=1 skips the check.
#   only_on "week 2"   only_on "day 1"   only_on ""   (empty: every scheduled day)
only_on() {
    local when=$1 actual
    [ -n "$when" ] || return 0
    if [ "${FORCE:-}" = 1 ]; then log "FORCE=1: not checking for $when"; return 0; fi
    case "$when" in
        "day "*)  actual="day $(TZ=Asia/Jakarta date +%-d)" ;;
        "week "*) actual="week $(week_of_month_wib)" ;;
        *) log "only_on: cannot read '$when'"; exit 2 ;;
    esac
    if [ "$actual" = "$when" ]; then log "today is $actual: proceeding"; return 0; fi
    log "today is $actual, not $when: nothing to do"
    exit 0
}
