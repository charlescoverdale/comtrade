# Changelog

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
