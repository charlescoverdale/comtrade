# Changelog

## comtrade (development version)

Most of the package has been rewritten. Every function was checked
against the UN’s own figures, and many gave no data or wrong data
before. Results change.

### Countries that returned nothing

- The United States, France, India, Switzerland and Norway have data.
  The UN has its own numbers for them, and the package used the ISO
  ones.

- A country that split or merged gets the UN’s number for the year asked
  for, such as West Germany’s before 1991.

- Any country the UN lists can be asked for, by ISO code or UN number. A
  code that does not exist is an error, with a suggestion.

### Functions that never worked

- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md),
  [`ct_share()`](https://charlescoverdale.github.io/comtrade/reference/ct_share.md)
  and the `rca` column of
  [`ct_compare()`](https://charlescoverdale.github.io/comtrade/reference/ct_compare.md)
  asked for the world as a reporting country, which the UN does not
  have. World totals are now the sum of all the countries that reported.

- [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md)
  and
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
  return partners, not the world alone or an error.

- [`ct_services()`](https://charlescoverdale.github.io/comtrade/reference/ct_services.md)
  finds a country’s figures in whichever edition of the services
  classification it uses.

- Several years at once, and monthly data for a year, work without a
  key.

### Wrong or missing figures

- The UN sends at most 500 rows without a key and does not say when it
  has left some out. Large requests are now split, and the result is
  checked against the UN’s own count of rows.

- [`ct_concordance()`](https://charlescoverdale.github.io/comtrade/reference/ct_concordance.md)
  uses the UN’s table. The old one had been written by hand and put
  whole chapters in the wrong group: rubber, for one, was under crude
  materials. A chapter that spans several groups has a row for each, and
  codes of any length work. The new column `products` counts the
  six-digit products in each match.

- Shares in
  [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md)
  and
  [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md)
  are of the country’s reported total, and
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
  uses exact shares, not rounded ones. Its new column `unspecified_pct`
  says how much trade had no partner or product named.

- [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md)
  gives a missing value when a country has not reported its exports or
  imports, and no longer fails when only one of them exists.

- [`ct_growth()`](https://charlescoverdale.github.io/comtrade/reference/ct_growth.md)
  leaves growth missing after a gap in the years, and says which are
  missing.

- Weights and quantities that were not reported are missing, not 0.

- [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
  and
  [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md)
  use the UN’s lists, which now come with the package. Searches work at
  every level, for HS, SITC, BEC and services.

- The default year is the last one the country has reported. It was
  always last year, for which many countries have no data yet.

### Other changes

- Two links follow the UN’s pages to their new addresses: the terms of
  use and the economic classifications.

- [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md)
  and
  [`ct_services()`](https://charlescoverdale.github.io/comtrade/reference/ct_services.md)
  have new columns `reporter_iso` and `partner_iso`.
  [`ct_available()`](https://charlescoverdale.github.io/comtrade/reference/ct_available.md)
  covers services, monthly data and years before

  1988. 

- When the UN refuses a request, its own explanation is shown. Before, a
  used-up allowance was reported as a bad key.

- The key goes in a header, not the web address, and
  [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md)
  no longer prints it.

- An empty reply is not saved, so new data are found the same day.

- [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md)
  deletes only files that comtrade downloaded. If you had pointed
  `options(comtrade.cache_dir = )` at a folder that held your own work,
  it deleted every `.rds` file in it. The default cache folder was never
  affected.

- The package needs httr2 1.2.2 and jsonlite.

## comtrade 0.1.2

CRAN release: 2026-12-02

- Requests to the Comtrade API now time out instead of hanging. httr2
  sets no transfer timeout, so a server that accepted the connection and
  then stopped sending stalled the session indefinitely. Every request
  now aborts if the connection takes over 20 seconds to open or the
  transfer moves under 1 byte per second for 60 seconds, and surfaces as
  the usual “Failed to connect to the Comtrade API” error. Set
  `options(comtrade.timeout = <seconds>)` for a hard cap on the whole
  request.

## comtrade 0.1.1

CRAN release: 2026-09-09

- Fixed the `donttest` check ERROR reported for 0.1.0 on CRAN’s
  additional issues page. `ct_request()` called
  [`httr2::resp_body_json()`](https://httr2.r-lib.org/reference/resp_body_raw.html)
  on any response that was not an HTTP error, but the Comtrade API can
  return 2xx with an empty body and no content type. Parsing then failed
  inside httr2 with `Unexpected content type "NA"`, which is neither
  actionable for the caller nor survivable in an example. The response
  content type is now checked before parsing, and both the check and the
  parse raise an informative error naming the likely cause.

- Network-dependent examples now wrap their calls in
  [`tryCatch()`](https://rdrr.io/r/base/conditions.html) and guard on
  the result, so a rate-limited or unavailable API degrades the example
  gracefully instead of failing `R CMD check --run-donttest`.

- Expanded all acronyms in DESCRIPTION (HS, SITC, BEC, EBOPS, API) per
  CRAN reviewer feedback.

## comtrade 0.1.0

CRAN release: 2026-04-13

- Initial CRAN release.
- Core data retrieval:
  [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md)
  for goods,
  [`ct_services()`](https://charlescoverdale.github.io/comtrade/reference/ct_services.md)
  for services.
- Reference tables:
  [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md),
  [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md),
  [`ct_available()`](https://charlescoverdale.github.io/comtrade/reference/ct_available.md).
- Trade analytics:
  [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md),
  [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md),
  [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md),
  [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md),
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md),
  [`ct_growth()`](https://charlescoverdale.github.io/comtrade/reference/ct_growth.md),
  [`ct_share()`](https://charlescoverdale.github.io/comtrade/reference/ct_share.md),
  [`ct_compare()`](https://charlescoverdale.github.io/comtrade/reference/ct_compare.md).
- Classification concordance:
  [`ct_concordance()`](https://charlescoverdale.github.io/comtrade/reference/ct_concordance.md)
  with built-in HS/SITC/BEC mapping.
- Key management:
  [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md),
  [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md).
- Works without an API key (preview endpoint). Free key available for
  full access.
- 16 exported functions, 5 dependencies (cli, httr2, stats, tools,
  utils).
