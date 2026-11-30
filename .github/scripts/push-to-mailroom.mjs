#!/usr/bin/env node
// Push a delivered newsletter issue to mailroom as a campaign.
//
// Usage: node push-to-mailroom.mjs <issue-folder>
//
// Reads <issue-folder>/newsletter.md for the `subject` / `preview` / `date`
// frontmatter and <issue-folder>/newsletter.html for the body, then POSTs to
// mailroom's POST /v1/campaigns.
//
// Three properties of that endpoint carry the safety of this step, see
// mailroom/src/app/api/v1/campaigns/route.ts:
//   - Idempotency-Key    a re-run of this workflow cannot double-send to the list.
//                        Keyed on the issue date, so it is stable across retries.
//   - schedule_at        creates a `scheduled` campaign rather than sending on the
//                        spot, leaving a cancellation/edit window in the mailroom
//                        Review page. Two ways to set it, in priority order:
//                          MAILROOM_SCHEDULE_TIME_WIB="HH:MM" — the next future
//                          occurrence of that wall-clock time in Asia/Jakarta
//                          (fixed UTC+7, Indonesia has no DST, so a plain offset
//                          is correct here — no IANA tz database needed). This is
//                          what draft-weekly-insights.yml uses: drafted ~1am WIB,
//                          scheduled for that same day's 10am WIB, so the ~9-hour
//                          gap between draft and send doubles as the review
//                          window — no extra relative delay needed on top.
//                          MAILROOM_SCHEDULE_DELAY_MINUTES — the older relative
//                          mode (send N minutes from whenever this script
//                          happens to run), for callers with no fixed daily slot.
//                          Set to 0 to send immediately. Ignored if
//                          MAILROOM_SCHEDULE_TIME_WIB is set.
//   - series             groups recurring issues into one newsletter for combined
//                        stats; the endpoint documents this exact weekly case.
// The campaign pipeline also skips unsubscribed contacts and injects the unsubscribe
// footer and List-Unsubscribe header, so the newsletter HTML carries none of that.
//
// Audience: exactly one of MAILROOM_GROUP_ID / MAILROOM_SEGMENT_ID, or neither for
// audience:"all" — mirrors the endpoint's own "exactly one of group_id | segment_id |
// audience:all" rule. MAILROOM_EXCLUDE_SEGMENT_IDS (comma-separated) layers on top of
// any of the three base modes — confirmed the endpoint applies exclusion the same way
// regardless of base targeting, so "everyone in this group except this segment" is a
// real, supported combination, not just "exclude within a segment."

import { die, postToMailroom, readIssue } from "./mailroom.mjs";

const folder = process.argv[2];
if (!folder) die("no issue folder given. Usage: push-to-mailroom.mjs <issue-folder>");

const {
  MAILROOM_API_KEY,
  MAILROOM_API_URL = "https://mailroom.supertype.ai/api/v1/campaigns",
  MAILROOM_FROM,
  MAILROOM_GROUP_ID,
  MAILROOM_SEGMENT_ID,
  MAILROOM_EXCLUDE_SEGMENT_IDS,
  MAILROOM_REPLY_TO,
  MAILROOM_SCHEDULE_TIME_WIB,
  MAILROOM_SCHEDULE_DELAY_MINUTES = "60",
  // "1" on a week the weekly lands next to the monthly: store the issue as a digest-only
  // campaign (never emailed). It reaches the Sectors weekly digest only when someone
  // clicks "Sync to Sectors" on it in the Mailroom dashboard.
  MAILROOM_DIGEST_ONLY,
  DRY_RUN,
} = process.env;
const digestOnly = MAILROOM_DIGEST_ONLY === "1";

/** Next future UTC instant matching "HH:MM" on a Jakarta (WIB, fixed UTC+7) wall clock. */
function nextWIBOccurrence(hhmm) {
  const m = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(hhmm);
  if (!m) die(`MAILROOM_SCHEDULE_TIME_WIB must be "HH:MM" (24h), got "${hhmm}"`);
  const [, hh, mm] = m;
  const WIB_OFFSET_MS = 7 * 60 * 60 * 1000;
  const now = Date.now();
  const nowWIB = new Date(now + WIB_OFFSET_MS);
  const todayAtTimeWIB = Date.UTC(nowWIB.getUTCFullYear(), nowWIB.getUTCMonth(), nowWIB.getUTCDate(), Number(hh), Number(mm));
  let candidateUTC = todayAtTimeWIB - WIB_OFFSET_MS;
  if (candidateUTC <= now) candidateUTC += 24 * 60 * 60 * 1000; // already passed today — use tomorrow
  return new Date(candidateUTC).toISOString();
}

if (!MAILROOM_API_KEY) die("MAILROOM_API_KEY is not set");
if (!MAILROOM_FROM) die("MAILROOM_FROM is not set (must be a verified sender)");

const { fm, html, issueDate, issueType } = readIssue(folder);

// The skip_draft fixture opens a real PR, and merging it would otherwise create a
// real campaign. Refuse outright: a fixture is for testing the plumbing, never for
// sending. Close that PR rather than merging it.
if (/^\[FIXTURE\]/i.test(fm.subject)) {
  die(
    "this is a skip_draft fixture issue, not a real one, and must never be sent. " +
      "Close the fixture PR instead of merging it."
  );
}

if (MAILROOM_GROUP_ID && MAILROOM_SEGMENT_ID) {
  die("set at most one of MAILROOM_GROUP_ID / MAILROOM_SEGMENT_ID, not both");
}

const excludeSegmentIds = MAILROOM_EXCLUDE_SEGMENT_IDS
  ? MAILROOM_EXCLUDE_SEGMENT_IDS.split(",").map((id) => id.trim()).filter(Boolean)
  : [];

const payload = {
  from: MAILROOM_FROM,
  subject: fm.subject,
  html,
  name: `${issueType} ${issueDate}`,
  series: issueType,
  ...(fm.preview ? { preheader: fm.preview } : {}),
  ...(MAILROOM_REPLY_TO ? { reply_to: MAILROOM_REPLY_TO } : {}),
  // Exactly one of group_id | segment_id | audience:"all" is required by the endpoint for
  // a send. A digest-only issue has no audience at all, which is also the safety net: a
  // Mailroom that predates digest_only rejects it instead of sending it to the list.
  ...(digestOnly
    ? {}
    : {
        ...(MAILROOM_GROUP_ID ? { group_id: MAILROOM_GROUP_ID } : MAILROOM_SEGMENT_ID ? { segment_id: MAILROOM_SEGMENT_ID } : { audience: "all" }),
        ...(excludeSegmentIds.length ? { exclude_segment_ids: excludeSegmentIds } : {}),
      }),
};

if (digestOnly) {
  // No schedule: nothing is sent. sent_at stands for the issue date at the usual 10:00 WIB
  // send time, which is what the digest derives its reporting week from.
  payload.digest_only = true;
  payload.sent_at = `${issueDate}T03:00:00Z`;
} else if (MAILROOM_SCHEDULE_TIME_WIB) {
  payload.schedule_at = nextWIBOccurrence(MAILROOM_SCHEDULE_TIME_WIB);
} else {
  const delay = Number(MAILROOM_SCHEDULE_DELAY_MINUTES);
  if (!Number.isFinite(delay) || delay < 0) {
    die(`MAILROOM_SCHEDULE_DELAY_MINUTES must be a non-negative number, got "${MAILROOM_SCHEDULE_DELAY_MINUTES}"`);
  }
  if (delay > 0) {
    payload.schedule_at = new Date(Date.now() + delay * 60_000).toISOString();
  }
}

// Its own key for a digest-only issue, so it can never replay or block a real send's record.
const idempotencyKey = `${issueType}_${issueDate}${digestOnly ? "_digest" : ""}`;

console.log(`issue folder : ${folder}`);
console.log(`subject      : ${payload.subject}`);
console.log(`series       : ${payload.series}`);
console.log(`audience     : ${digestOnly ? "none (digest only)" : payload.group_id ? `group ${payload.group_id}` : payload.segment_id ? `segment ${payload.segment_id}` : "all contacts"}${!digestOnly && excludeSegmentIds.length ? `, excluding segment(s) ${excludeSegmentIds.join(", ")}` : ""}`);
console.log(`schedule     : ${digestOnly ? "digest only, never emailed (sync it from the dashboard)" : (payload.schedule_at ?? "immediate")}`);
console.log(`idempotency  : ${idempotencyKey}`);
console.log(`html bytes   : ${html.length}`);

if (DRY_RUN === "1") {
  console.log("\nDRY_RUN=1, not posting.");
  process.exit(0);
}

const campaign = await postToMailroom(MAILROOM_API_URL, {
  apiKey: MAILROOM_API_KEY,
  body: payload,
  headers: { "idempotency-key": idempotencyKey },
  what: "campaign create",
});

console.log(`\nmailroom accepted the campaign: ${JSON.stringify(campaign)}`);
