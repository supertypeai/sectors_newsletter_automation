#!/usr/bin/env bash
# Draft one newsletter issue, email a [TEST] copy, create the scheduled mailroom campaign
# and commit the issue folder. If nobody does anything, the issue ships at 10:00 WIB;
# review and cancel happen on mailroom's Review page. See .github/README.md.
#
# The one pipeline for every issue type, run from the repository root by
#   - runners, on schedule: .dagu/workflows/draft-<type>.yaml
#   - GitHub, by hand:      .github/workflows/draft-issue.yml
#
#   draft-issue.sh <issue-type>
#
#   FORCE=1          skip the "is it this type's day?" check, never the already-sent check
#   DRY_RUN=1        real data, Claude and humanizing; no upload, email, campaign or commit
#   SKIP_DRAFT=1     a fixture instead of Claude, to test delivery for free; no campaign
#   DIGEST_ONLY      auto | true | false; default auto for the weekly, false otherwise
#   NEWSLETTER_HOME  where the issue is written; newsletter-dryrun/ keeps it out of git

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
. .github/scripts/lib.sh

ISSUE_TYPE=${1:?usage: draft-issue.sh <issue-type>}

# ---------------------------------------------------------------- per-type settings
# The only place an issue type is configured. audience: all | all-but-insider | insider
case "$ISSUE_TYPE" in
    weekly-insights-v2)       when=""       audience=all             digest=auto ;;
    monthly-market-pulse)     when="day 1"  audience=all             digest=false ;;
    single-company-deep-dive) when="week 2" audience=insider         digest=false ;;
    three-stock-story)        when="week 2" audience=all-but-insider digest=false ;;
    sector-spotlight)         when="week 3" audience=all-but-insider digest=false ;;
    *) log "unknown issue type: $ISSUE_TYPE"; exit 2 ;;
esac
only_on "$when"

today=$(today_wib)
issue="newsletter_${today}_${ISSUE_TYPE}"

# A re-run, retry or late duplicate finds today's issue on the branch and does nothing:
# no second draft, test email or campaign.
if [ -f "newsletter/$issue/newsletter.md" ]; then
    log "newsletter/$issue is already committed: nothing to do"
    exit 0
fi

# ---------------------------------------------------------------- environment
export NEWSLETTER_HOME="${NEWSLETTER_HOME:-$PWD/newsletter}" NEWSLETTER_UNATTENDED=1
# Nobody can approve a credit-guard prompt; sectors.mjs refuses >5-credit batches without it.
export SECTORS_CONFIRM=1
folder="$NEWSLETTER_HOME/$issue"

# Next to the monthly pulse (the 1st, WIB, is today, yesterday or tomorrow) subscribers get
# only the monthly; this issue is stored digest-only in mailroom, never emailed.
case "${DIGEST_ONLY:-$digest}" in
    true) export MAILROOM_DIGEST_ONLY=1 ;;
    auto)
        if [ "$(TZ=Asia/Jakarta date +%-d)" -le 2 ] || [ "$(TZ=Asia/Jakarta date -d tomorrow +%-d)" = 1 ]; then
            export MAILROOM_DIGEST_ONLY=1
        fi ;;
esac
log "digest-only: ${MAILROOM_DIGEST_ONLY:-no}"

case "$audience" in
    all-but-insider) export MAILROOM_EXCLUDE_SEGMENT_IDS="${MAILROOM_INSIDER_SEGMENT_ID:?is required for the $audience audience}" ;;
    insider) export MAILROOM_SEGMENT_ID="${MAILROOM_INSIDER_SEGMENT_ID:?is required for the $audience audience}"; unset MAILROOM_GROUP_ID ;;
esac

# Exact versions from the lockfiles: Claude Code and Storing (package.json beside this
# script), Puppeteer for the chart PNGs (the skill's). Same versions on runners and GitHub.
npm ci --prefix .github/scripts
npm ci --prefix sectors-newsletter-generator
export PATH="$PWD/.github/scripts/node_modules/.bin:$PATH"

# ---------------------------------------------------------------- draft, or a fixture
if [ "${SKIP_DRAFT:-}" = 1 ]; then
    .github/scripts/fixture-issue.sh "$folder" "$ISSUE_TYPE" "$today"
else
    : "${CLAUDE_CODE_OAUTH_TOKEN:?is not set: run 'claude setup-token' locally to mint a one-year token}"
    node sectors-newsletter-generator/scripts/sectors.mjs "idx-total/?start=2026-07-01&end=2026-07-02" >/dev/null

    # Claude Code finds skills under .claude/skills/. The guard hook denies every Supabase
    # write and any SQL that is not an approved query, registered whether or not the
    # connector is configured below: fail closed.
    mkdir -p .claude/skills "$NEWSLETTER_HOME"
    ln -sfn "$PWD/sectors-newsletter-generator" .claude/skills/st-sectors-newsletter
    ln -sfn "$PWD/st-sectors-dbquery" .claude/skills/st-sectors-dbquery
    jq -n --arg cmd "node $PWD/st-sectors-dbquery/scripts/supabase-guard.mjs" \
        '{hooks: {PreToolUse: [{matcher: "mcp__supabase__.*", hooks: [{type: "command", command: $cmd}]}]}}' \
        > .claude/settings.json

    # The token never goes in a tracked file. jq --arg JSON-escapes whatever it holds.
    mcp=()
    if [ -n "${SUPABASE_ACCESS_TOKEN:-}" ]; then
        mcp_config="$(mktemp -d)/supabase-mcp.json"
        jq -n --arg token "$SUPABASE_ACCESS_TOKEN" '{mcpServers: {supabase: {
            type: "http",
            url: "https://mcp.supabase.com/mcp?project_ref=rfiycxgjbnkefczvbosm&read_only=true",
            headers: {Authorization: ("Bearer " + $token)}}}}' > "$mcp_config"
        mcp=(--mcp-config "$mcp_config")
    fi

    # Today's WIB date is passed in, never inferred: SKILL.md Hard rule 11. ANTHROPIC_API_KEY
    # is kept from Claude, where it would outrank the OAuth token and bill per token.
    env -u ANTHROPIC_API_KEY claude -p "Write this week's ${ISSUE_TYPE} newsletter issue using the st-sectors-newsletter skill. Deliver to \$NEWSLETTER_HOME. Today's date in Asia/Jakarta (WIB) time is $today — use this exact date as the issue date not whatever date your own environment reports (which may be UTC and several hours behind WIB depending on when this run fires). This is an unattended CI run with no one to answer: never ask the user anything, never wait for approval and never stop to offer a menu. Wherever the skill says to ask, confirm or let the user choose, take the most conservative option and keep going. If the ask does not name a sector, company or set of stocks, pick one the way the workflow doc describes. Use the exchange definition (idx_daily_data) for any foreign flow figure. Database reads go only through the st-sectors-dbquery skill and its approved queries: never write SQL of your own and never run a query that is not in its approved-queries folder. If the Supabase connector or an approved query is unavailable, use the API route the workflow doc gives, and where there is none leave that figure out. If scripts/social-posts.mjs fails or returns nothing, cut that finding and never replace it with a generated chart. Credit-guard approvals are already given through SECTORS_CONFIRM. Record every default, assumption and omission in a separate run-notes.md file in the issue folder, never in newsletter.html, never in newsletter.md and never in the reader-facing Appendix." \
        --permission-mode bypassPermissions --model claude-sonnet-5-5 --effort medium "${mcp[@]}"
fi

# Today's folder only: "the latest folder" would quietly re-publish an old issue.
for f in newsletter.md newsletter.html; do
    [ -s "$folder/$f" ] || { log "missing or empty: $folder/$f"; exit 1; }
done

# Rewrites prose between tags only, before the [TEST] email so the reviewed copy is the
# one that ships. Exits 0 on any provider failure: an outage costs polish, never the send.
if [ "${SKIP_DRAFT:-}" = 1 ]; then
    :
elif [ -n "${GEMINI_API_KEY:-}${OPENROUTER_API_KEY:-}${OPENAI_API_KEY:-}${ANTHROPIC_API_KEY:-}" ]; then
    node sectors-humanizer/scripts/humanize.mjs "$folder"
else
    log "no humanizing key set: shipping Claude's prose as written"
fi

rm -rf "$folder/data" "$folder/_draft"   # raw API fetches: scratch, not the record

if [ "${DRY_RUN:-}" = 1 ]; then
    log "DRY_RUN: stopping before upload, email, campaign and commit. The issue is in $folder"
    exit 0
fi

# ---------------------------------------------------------------- deliver
# Gmail and Outlook strip SVG and block data: URIs, so charts become hosted PNGs. Fails if
# any inline data URI survives. Compressed through Storing when STORING_API_KEY is set.
node .github/scripts/publish-charts.mjs "$folder"

MAILROOM_TEST_TO="${MAILROOM_TEST_TO:-aurellia@supertype.ai}" node .github/scripts/send-test.mjs "$folder"

# The send-gating step: the real campaign at 10:00 WIB today, or digest-only.
if [ "${SKIP_DRAFT:-}" != 1 ]; then
    MAILROOM_SCHEDULE_TIME_WIB="${MAILROOM_SCHEDULE_TIME_WIB:-10:00}" node .github/scripts/push-to-mailroom.mjs "$folder"
fi

# A plain git record of what shipped. The committer comes from GIT_AUTHOR_*/GIT_COMMITTER_*,
# which runners sets to its App and draft-issue.yml to github-actions[bot].
git add newsletter
if git diff --cached --quiet; then log "nothing new under newsletter/"; exit 0; fi
git commit -q -m "newsletter: $ISSUE_TYPE $today"
branch=$(git rev-parse --abbrev-ref HEAD)
git pull -q --rebase --autostash origin "$branch"
git push -q origin "HEAD:$branch"
