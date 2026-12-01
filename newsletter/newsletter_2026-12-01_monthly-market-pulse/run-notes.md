# Unattended-run notes, 2026-12-01

`NEWSLETTER_UNATTENDED=1` CI run, no human reachable. This file is never sent and is not part of `newsletter.md` or `newsletter.html`. Items marked **REVIEW** need a person's eyes before send.

## Defaults and assumptions
- **Issue type and date**: `monthly-market-pulse`, issue date 2026-12-01 (the WIB date supplied) in the frontmatter, folder name and every `utm_campaign`. Sent on a Tuesday; the Monday rule applies only to weekly-insights-v2.
- **Window**: `idx-total` last returns 2026-11-30, so `data_as_of` is 2026-11-30. Window is 31 Oct to 30 Nov (21 trading days, matching `most-traded` date keys). Base for rebased closes and index change is the 30 Oct close (IDR 8,858.72T).
- **Credit guard**: `SECTORS_CONFIRM=1` was pre-approved. Broker flow used a day-by-day `brokers/top` loop (21 calls, `n_brokers=100`, 42 credits), summed client-side. No dbquery fallback was needed for brokers.
- **Foreign flow**: exchange definition only, via approved `foreign-flow-range` (window 2026-11-02 to 2026-11-30) and `idx-retail-vs-foreign-flow-summary`, both run through the Supabase connector with only the `{{start}}`/`{{end}}` params filled and the header comments omitted. Event chart closes via approved `idx-recent-closes-for-symbol` (`n_days` 22, six symbols). No SQL of my own.
- **REVIEW, two foreign totals**: `foreign-flow-range` (close-valued) gives -IDR 2.91T; the summary query (traded value) gives -IDR 2.49T. The issue publishes only -IDR 2.91T and uses the summary query's retail net, day counts and correlation. The 17% gap is larger than the 1.5% the query header documents.
- **Movers**: `companies/top-changes` 30d. MKNT (+190.91%, IDR 11 to 32) dropped from gainers: suspended by the exchange from 6 Nov, zero volume on every session since, so the close is a stale quote. Remaining nine reconciled to `daily/` closes; TFCO had 7 zero-volume sessions, kept. Exact API percentages are used in tables and chart.
- **Chart**: `moversChart` (w 1060) and `eventLines`, SVG plus PNG via `svg2png.mjs` because the HTML needs a raster image. Event chart groups: MORA, BSWD, MTEL against BBCA, BBRI, BMRI. No `social-posts.mjs` run (not used by this type).
- **Most traded**: one `most-traded` call (n_stock=10), summed per symbol. Volumes are sums of days each name was in a daily top ten, so they are lower bounds for BRMS, KOTA, DEWA.
- **Valuation**: `company/report/<sym>/?sections=valuation`, P/E is the 2026 entry of `historical_valuation`, peer average from the same row. BBCA, TLKM forward P/E from `forward_pe`; BRPT and BREN have none (null, omitted). No dividend section pulled.
- **Closer Look actions**: BBCA company page, TLKM `/workflow`, BRPT `/indonesia/news`, BREN `/idx/broker/ni`. Four cards, BRPT and BREN are caution cases.
- **Upcoming Events**: live sheet fetched; one row (9 to 10 Dec 2026) is still upcoming and is shown.
- **CTA**: fixed copy verbatim.
- **UTM_CONVENTION.md** (`_shared/`) not re-read; UTM pattern copied from the prior issue and `newsletter-format.md`.

## Omissions
- No macro table (BI rate, rupiah, bond yields, commodities): none had a dated, in-window primary reading pulled this run, so only events with a measured stock impact are in the issue.
- No `daily/` fetch for index levels (IHSG); the issue uses IDX total market cap only.
- No BPS, BI or exchange primary release was fetched. Dates and figures for the HSC list, FTSE Russell, MSCI and the DSSA case come from the `news/` endpoint bodies and the cited portals. **REVIEW** the sourcing bar: no regulator, central-bank or exchange release was read directly, so it is not cleared. The MSCI 30 Apr 2027 and 30 Jun 2027 dates and the seven remaining Global Standard stocks come from news coverage (Kompas, Kontan), not MSCI's own document.
- The week-of-7 Dec FTSE "list final" date and 21 Dec effective date come from a Bisnis summary of the FTSE announcement.
- OJK's Rp2.1 trillion fines on DSSA, BREN and CUAN were announced 16 Oct and paid by 29 Oct (a web search found this), which is before the window. The in-window Bisnis piece of 24 Nov only restates them, so the fines are not presented as a November event. Reports disagree on which legal entities were fined, so no sanctioned party is named.
- MORA's HSC membership comes from a Bisnis 15 Nov list; BSWD's from a CNBC Indonesia 26 Nov banks list; MTEL's from the FTSE Russell removal list (that list covers HSC names, and MTEL is not confirmed on IDX's own 383 list, which the issue states as FTSE only).
- BBCA's index weight (10.38%), BBRI (9.95%) and BMRI (7.82%) come from the Kontan 15 Nov piece (search summary), not recomputed.
- The 13 Nov, 27 Nov and 30 Nov event dates: 13 Nov is the effective date of the exclusion (announced 11 to 12 Nov). The 27 Nov band is not drawn on the chart because it sits next to 30 Nov.
- Broker paragraph: registry cohort for `CC` and `NI` is mixed and `PP` is retail, so the issue names them only as the three largest net buyers and attaches no cohort label.
- Counting facts in the broker paragraph (462 sellers, 357 buyers, IDR 8.74T and IDR 5.83T gross, 66.7% share) are summed from the `foreign-flow-range` rows.

## Checks run
- No `$`, em dash, en dash, `&mdash;`, `&ndash;` or spaced hyphen in either file. Every `<a>` carries `#9E0142`. Third-party links appear only in Sources. Nothing committed or sent by this run.
