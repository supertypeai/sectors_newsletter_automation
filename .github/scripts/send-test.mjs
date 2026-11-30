#!/usr/bin/env node
// Send the drafted issue to a reviewer's inbox, so the PR can be reviewed against a
// real rendering instead of an HTML diff. Email clients are where the bugs actually
// show up: a table that collapses in Outlook, an image a client blocks, a subject
// that truncates in the inbox list. None of that is visible in a diff.
//
// Usage: node send-test.mjs <issue-folder>
//
// Goes through POST /api/v1/emails (transactional), NOT /campaigns, so it cannot
// touch the subscriber list no matter how the workflow is misconfigured: recipients
// are only ever whoever is listed in MAILROOM_TEST_TO (comma-separated). That safety
// comes with one honest caveat, worth remembering when reviewing:
//
//   A transactional send skips the campaign pipeline, so the test copy has no
//   unsubscribe footer, no List-Unsubscribe header, and no click tracking. Those
//   are injected by /campaigns at real send time. The body, layout, images and
//   subject are identical; the footer you see is not the one subscribers get.
//   /v1/emails also takes no `preheader`, so inbox preview text is not exercised.
//
// The subject is prefixed [TEST], matching what the dashboard's own send-test does,
// so a review copy can never be mistaken for the real issue in your inbox.

import { die, postToMailroom, readIssue } from "./mailroom.mjs";

const folder = process.argv[2];
if (!folder) die("no issue folder given. Usage: send-test.mjs <issue-folder>");

const {
  MAILROOM_API_KEY,
  MAILROOM_EMAIL_URL = "https://mailroom.supertype.ai/api/v1/emails",
  MAILROOM_FROM,
  MAILROOM_TEST_TO,
  MAILROOM_REPLY_TO,
  // "1" when the issue is digest-only this week: the subject says so, so nobody waits for
  // a subscriber send that is not coming, and remembers to review and sync it instead.
  MAILROOM_DIGEST_ONLY,
  DRY_RUN,
} = process.env;

if (!MAILROOM_API_KEY && DRY_RUN !== "1") die("MAILROOM_API_KEY is not set");
if (!MAILROOM_FROM) die("MAILROOM_FROM is not set (must be a verified sender)");
if (!MAILROOM_TEST_TO) die("MAILROOM_TEST_TO is not set (comma-separated reviewer address(es))");

const { fm, html, issueDate, issueType } = readIssue(folder);

// Comma-separated so MAILROOM_TEST_TO can hold one reviewer or several — POST
// /v1/emails already accepts `to` as a string or an array, so a single address
// still round-trips exactly as before (array of one).
const testTo = MAILROOM_TEST_TO.split(",").map((e) => e.trim()).filter(Boolean);

const payload = {
  from: MAILROOM_FROM,
  to: testTo,
  subject: `${MAILROOM_DIGEST_ONLY === "1" ? "[TEST, digest only: review and Sync to Sectors]" : "[TEST]"} ${fm.subject}`,
  html,
  ...(MAILROOM_REPLY_TO ? { reply_to: MAILROOM_REPLY_TO } : {}),
};

console.log(`issue        : ${issueType} ${issueDate}`);
console.log(`to           : ${payload.to.join(", ")}`);
console.log(`subject      : ${payload.subject}`);
console.log(`html bytes   : ${html.length}`);

if (DRY_RUN === "1") {
  console.log("\nDRY_RUN=1, not sending.");
  process.exit(0);
}

const sent = await postToMailroom(MAILROOM_EMAIL_URL, {
  apiKey: MAILROOM_API_KEY,
  body: payload,
  what: "test send",
});

console.log(`\ntest email sent: ${JSON.stringify(sent)}`);
