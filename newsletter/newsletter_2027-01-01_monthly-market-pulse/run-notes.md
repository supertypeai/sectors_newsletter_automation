# Run notes: monthly-market-pulse, 2027-01-01 (unattended CI run)

Internal only. Nothing here appears in newsletter.md, newsletter.html or the Appendix.

## Dates and window
- Issue date 2027-01-01 (WIB, as instructed). The API's own "today" was 2026-12-31 and rejected an end date of 2027-01-01, so the fetch end date was 2026-12-30.
- `data_as_of` 2026-12-30 (latest `idx-total` row). Window 2026-11-30 to 2026-12-30, 21 trading days in `most-traded`.
- `brokers/top` returned an empty result for 2026-12-30 (not yet loaded), so the broker totals cover 20 sessions, 30 Nov to 29 Dec. The copy says "30 November to 29 December".

## Supabase and foreign flow
- The Supabase connector failed to connect (AUTH_HEADER_REJECTED, HTTP 401, invalid access token), and a retry through ToolSearch failed the same way. No approved query ran. No SQL was written.
- Foreign flow is omitted everywhere. The only API route (`foreign-flow/{symbol}`) is the broker-domicile definition, and the exchange definition (`idx_daily_data`) needs the approved `foreign-flow-range` or `idx-window-movers-with-foreign-flow` query, which was unreachable. Press-quoted foreign totals (for example Rp 132.9T for the year and the Rp 577.78B net buy on 29 Dec) were deliberately not used, since they could not be verified against the exchange definition.
- Consequences: the stat tile for net foreign flow was replaced (60% state share, rupiah, OJK fines tiles instead). The Broker Flow "who took the other side" paragraph uses broker-house net positions from `brokers/top` and the `brokers/` registry flags, and says explicitly that a house label does not describe the investor. The Closer Look cards use 30d price, close and P/E vs peer average instead of a net foreign tile. `idx-retail-vs-foreign-flow-summary` was not available, so there is no retail vs foreign comparison.
- Event impact used `daily/{symbol}` closes from the API instead of the approved `idx-recent-closes-for-symbol` and `idx-window-movers-with-foreign-flow`. Phase windows were measured from closes: 28 to 29 Dec for the levy day, 30 Nov to 30 Dec for the month, 18 to 23 Dec for the controller-linked trio.

## Credit guard
- `SECTORS_CONFIRM=1` was already set, as stated. The `brokers/top` loop (21 calls at 2 credits each, plus the `brokers/` registry) ran under it. Total spend this run was roughly 75 credits (idx-total 1, top-changes 2, most-traded 2, brokers/top 42, valuation reports 5, daily and news pulls, corporate-actions 7). The 2026-12-30 broker call returned empty and was excluded.

## Defaults and judgement calls
- Thesis chosen: the month's damage sat in regulation, enforcement and dilution names while the big banks held. Stated as a measured contrast (banks within 2.2% from 1 Dec, miners down 13% to 36%), with mechanisms labelled and analyst estimates attributed by house name only.
- Closer Look names (BBCA, BBRI, BRMS, RATU) were picked on data reasons without the foreign-flow criteria in the workflow doc (largest foreign sale), because that data was unavailable. BRMS is the caution case.
- The 11 Nov-style "Names worth a look" action links point only to pages known to exist: company pages, `/indonesia/news`, `/workflow`.
- Top Movers keep all ten names from `companies/top-changes`. `data-quality.md` has no band for 30d movers, so none were excluded. FORU (IDR 39) and other low-priced names were kept.
- No inline source citations in the body, per the type's rule. Brokerage views (BRI Danareksa Sekuritas, Phintraco Sekuritas) are attributed by house name as the workflow's causation policy allows, with no price targets quoted.
- Source discrepancy: Kompas lists the IDR 2.1T OJK fines as DSSA 1.5T, BRMS 0.5T and CUAN 0.1T, while CNN Indonesia lists DSSA, BREN and CUAN. The issue names only DSSA and CUAN (both sources agree) and does not say which of BRMS or BREN carried the third case. The wording also states that coverage does not name the listed companies as the fined parties.
- Index levels (IHSG) were not used: sources disagreed on the 30 Dec close (5,120.60 vs 5,151.48). Market cap from `idx-total` carries the index move.
- Sourcing bar (workflow section 6): one regulator-linked item is relayed by portals (OJK statements via CNN Indonesia, Kompas, Kontan), but no primary research note or regulator release was fetched. Sources are portal-level.
- KOTA, PACK, FORU, DEWA and the Aluwi items come from the Sectors `news/` feed; URLs in Sources are the `source` field of those records, published by Emitennews, Investor.id and Kompas.
- What to Watch rows come from `corporate-actions/` (4 Jan BBRI and BMRI ex-dates, KOTA rights issue 11 to 20 Jan) and from the Kontan and Jakarta Globe pieces (MSCI consultation to 30 Apr 2027, decision by 30 Jun 2027). The FOMC minutes (31 Dec) were dropped because they fall before the issue date.
- Upcoming Events block omitted: every row in the live Google Sheet is dated before 2027-01-01 (latest 9 to 10 Dec 2026).
- `scripts/social-posts.mjs` was not run: it is for weekly-insights-v2, and this type renders its own charts.
- Charts are delivered as SVG (`chart-before-during-after.svg`, `chart-30d-movers.svg`), PNG not requested. The HTML references the SVG files by relative path, as delivery.md specifies, and email clients may not render SVG, so hosting or rasterising before send is a follow-up for whoever sends the issue.
- Company names in the HTML were taken from the API where available (top-changes, most-traded) and from the news feed for the rest. DSSA, CUAN, AADI, SINI, PTRO, BBRI, BMRI, BBCA, AMMN, MDKA names were written from prior knowledge or news titles, not from an API field, and are worth a check.
- `samples/monthly-market-pulse/` was not refreshed (the existing sample is stale: it has `$` tickers and inline citations, which this issue does not follow). `queries.md` was not rewritten.
- The ticker links in the Sources list titles are plain text inside the headline anchor text, so they are not separately linked.

## Checks run
- grep for `$`, em dash, en dash, `&mdash;`, `&ndash;`, spaced hyphen: no hits in either output file (the one `$` in a source title was reworded to a neutral description).
- Every bare ticker in the HTML body outside Sources sits inside an `<a>`, apart from a company name that contains a ticker-like word ("VKTR Teknologi Mobilitas").
- Every broker code links to `sectors.app/idx/broker/<code>`.
- No ticker with a `$` prefix. Fixed CTA and disclaimer markup used verbatim.
