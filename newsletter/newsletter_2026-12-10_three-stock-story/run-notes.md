# Unattended-run notes, 2026-12-10

Run with `NEWSLETTER_UNATTENDED=1`, `SECTORS_CONFIRM=1` and nobody to ask. Defaults, assumptions and omissions:

- **Issue date**: 2026-12-10 (WIB) as instructed, used for `date:`, the folder name and every `utm_campaign`. `data_as_of` is 2026-12-09, the latest close the API returned.
- **Delivery folder**: `$NEWSLETTER_HOME` (`<repo-root>/newsletter/`).
- **Exchange and type**: IDX; three-stock-story as asked. No stocks were named, so the trio was picked per the workflow doc.
- **Why this trio**: `filings/` surfaced only majority-holder purchases (IMPC, AKRA, SRTG), the same pattern as the 2026-11-12 issue, and IMPC was covered on 2026-08-12, so that pattern was set aside. `companies/top-changes/` (30d) showed TBIG at +39.5% and MTEL at -28.8%, both tower companies. Adding TOWR gave the three listed tower names in the sub-sector, all with revenue growth and different share price paths.
- **Screen test (workflow 1a)**: window 9 Nov to 9 Dec close (the API's 30d base), no threshold tuned. The opposite outcome (all three moving together) would not have made an issue, which is acknowledged. A shifted window gives the same ordering (TBIG up, TOWR roughly flat, MTEL down). No single name produces the pattern. Mundane causes checked: MTEL index removal and HSC status are named in the issue; TBIG also carries HSC status. No sample size is quoted, so no percentage-of-universe claim is made.
- **Why TBIG rose**: no fetched source gave a reason for the 30-day rebound, so the issue lists dated events and states no cause.
- **Credits**: `company/report` run once per ticker (5 credits each, SECTORS_CONFIRM=1 set), `filings/` and `daily/` as separate calls.
- **Database**: no Supabase or st-sectors-dbquery use was needed; every figure came from the Sectors API. No foreign flow figure appears.
- **Social posts**: `scripts/social-posts.mjs` is not part of this type and was not run.
- **Chart**: `rebasedLines` SVG plus a PNG via `svg2png.mjs`. The HTML and Markdown reference the PNG (email-safe, as in the 2026-11-12 issue); the SVG is kept beside it. The chart end label prints TOWR as "+0.0%" in gain green because the helper colours any non-negative value green; the issue text states 0.0%.
- **News facts**: statements attributed to Kontan and EmitenNews come from the `news/` endpoint summaries (body text), which are the only access to those articles. Direct fetches: EmitenNews 25 Nov (EDOTCO deal) and Investortrust 7 Dec (MSCI removal) succeeded; Kontan returned 403 and an EmitenNews dividend URL returned 404. Investortrust is therefore not in Sources (its facts match the EmitenNews 7 Dec item that is cited).
- **Source conflicts resolved**: TOWR interim dividend is IDR 449.75B in EmitenNews and Investor.id and IDR 449.76B in Kontan; the issue uses IDR 449.75B. TBIG nine-month profit change is -2.9% (Kontan 1 Dec), -2.72% (EmitenNews 8 Dec) and -2.94% (Kontan 2 Dec); -2.9% is used. EmitenNews 9 Dec says MTEL left "MSCI Global Small Cap", EmitenNews 7 Dec says "MSCI Small Cap Index"; the issue says "Small Cap index". A Detik article named TBIG as "Sarana Menara Nusantara" and quoted 800+ towers for EDOTCO; only CGS's 784 towers and 945 tenancies figure is used. Web-search snippets of share prices disagreed with the API and were ignored; the API governs.
- **HSC ownership**: the 96.6% (TBIG) and 95.6% (MTEL) concentration figures are exchange-reported and cited; the API holder percentages (TBIG 81.3%, MTEL 71.8%) are a different measure and both are shown with their sources.
- **Percentage precision**: one decimal everywhere, so source figures such as 4.06% and 96.56% appear as 4.1% and 96.6%.
- **Dropped fields**: TBIG, TOWR and MTEL `company_name` and `pe` came back null in `overview`, so names come from the API news and screener (`top-changes`) names; no valuation multiples are quoted. TOWR consensus revenue growth (3.2%) was left out because it sits oddly against nine-month revenue growth of 14.2%; only its EPS growth estimate is quoted.
- **52-week highs**: from `overview.all_time_price["52_w_high"]` for all three; the 90-day high and low rows use the same field. Intraday-based, so they can differ from the closing series.
- **Upcoming Events**: sheet fetched live. The latest row (9th and 10th December 2026) begins before the 10 Dec issue date and the other three are earlier, so the block is dropped.
- **Sources list**: headlines keep their original text, including tickers and "Rp" amounts, and tickers there are not linked, as in the 2026-11-12 issue.
- **Sample diff**: `samples/three-stock-story/` uses an older format (`$` tickers); the skeleton and `company-issue-components.md` were followed and no `$` was reproduced.
- **Not done**: `samples/three-stock-story/` not refreshed, nothing committed.
- No question was put to a human at any point.
