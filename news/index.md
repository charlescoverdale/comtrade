# Changelog

## comtrade (development version)

### Comparative advantage

- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md)
  decides `has_advantage` before it rounds the index. An index between 1
  and 1.00005 was `FALSE`.
- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md)
  gives a message that world exports are not complete for the last three
  years. In January 2027, 18 countries that reported for 2023 were still
  missing for 2024.
- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md)
  gives a message for the European Union (`"EUR"`) and ASEAN (`"R4"`).
  Their exports leave out trade between members and world exports
  include it, so the index is only a rough guide, above all for the EU.
  The figures have not changed. The help page says how much it matters.

### Cut to ten functions

The package had 16 functions. It now does one thing: it gets the trade
in goods that countries report to the UN, whole and counted once, and
works out the measures that need care. The ones that have gone took one
line of R, or needed tables of their own that someone has to keep up to
date.

| Removed | Use instead |
|----|----|
| `ct_growth()` | `x <- ct_trade("GBR", flow = "X", year = 2019:2023)`, then `100 * (x$trade_value_usd[-1] / head(x$trade_value_usd, -1) - 1)`, once you have checked that no year is missing |
| `ct_share()` | [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md), which has a country’s exports and the world’s for each product: `100 * x$reporter_value / x$world_value` |
| `ct_compare()` | `ct_trade(c("GBR", "DEU"), commodity = "87", year = 2023)`, which takes several countries at once |
| `ct_services()` | The UN’s [services data](https://comtrade.un.org/) on its website, or the comtradr package |
| `ct_available()` | [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md) with no year gives the last one reported. The UN’s [data availability page](https://comtrade.un.org/en/data-availability) lists the rest |
| `ct_concordance()` | The [concordance](https://CRAN.R-project.org/package=concordance) package, or the UN’s [conversion tables](https://unstats.un.org/unsd/econstats/classifications/econ) |

[`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
no longer has the services codes, `classification = "EBOPS"`.

### If you used a removed function

These faults are in version 0.1.2:

- `ct_growth()` always failed without a key. With one, it called a
  change over a missing year “year on year”.
- `ct_share()` always returned an empty table.
- `ct_compare()` never filled its `rca` column. It gave French, US,
  Indian, Swiss and Norwegian trade as 0, and called every country
  “World”.
- `ct_services()` returned nothing by default, because it asked for a
  code that the services data do not have.
- `ct_available()` listed annual data on goods only.
- `ct_concordance()` used a table that had been written by hand. Eight
  HS chapters were in the wrong SITC section, such as arms and rubber.
  Twenty were in a BEC category that holds none of their products:
  clothing had the number of transport equipment. **Please check any
  result that you built on it.**

### Results that were wrong

**Please run your code again if you used one of these.**

- The United States, France, India, Switzerland and Norway had no data,
  as the reporting country or as the partner. The UN has its own numbers
  for them, and the package used the ISO ones. A country that split or
  merged now gets the UN’s number for the year.
- [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md)
  at 4 and 6 digits left out the largest products without a key. The UN
  sends at most 500 rows and does not say when it has left some out.
  Which 500 you get can change. On 29 December 2026 Australia’s top
  export in 2023 came out as gold, with 43 per cent. It is iron ore,
  with 24 per cent, and gold has 5. Large requests are now split, and
  the answer must match the UN’s own count of rows. If it does not, that
  is an error.
- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md)
  always returned an empty table. It asked for the world as a reporting
  country, and only countries report. World exports are now the sum over
  all countries that did.
- [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md)
  and
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
  by partner always failed.
- [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md)
  failed if a country had only exports or only imports. A side with no
  trade is now 0. If the country did not report that side at all, it is
  missing.
- A request for several years failed without a key. Monthly data always
  failed.
- Weights and quantities that were not reported were 0, and are now
  missing, or marked as the UN’s estimate in the new columns
  `weight_estimated` and `quantity_estimated`.
- Shares in
  [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md)
  and
  [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md)
  are of the total that the country reported.
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
  uses exact shares, not rounded ones. Its new column `unspecified_pct`
  says how much trade had no partner or product named.
- The labels of
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
  follow the US merger guidelines of 2023: 1,000 to 1,800 is moderate.
  They were 1,500 to 2,500. Only the label changes, not the index.
- [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md)
  had no name for most countries, and `ct_commodities("petroleum")`
  found nothing. Both now use the UN’s own lists, which come with the
  package.

### What works differently

- The default year is the last one that the country has reported, and a
  message says which. It was always last year, for which many countries
  have no data. With `reporter = "all"` you have to give a year.
- What you asked for and did not get is named in a warning, down to the
  country, year, partner, flow and product. You get the rows that there
  are, also if you ask for every country with every partner. If a
  country’s trade was reported under another number at the time, as
  South Africa’s was before 2000, the warning gives that number and its
  last year.
- [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md)
  stops for a year before 1988 in the Harmonised System, which did not
  exist yet. Use `classification = "SITC"`. It also stops for a single
  edition of the Harmonised System, such as `"H5"`. The UN has none to
  give in this service, so you got an empty table.
- Product codes are checked against the UN’s list before anything is
  sent, and so are all other arguments.
- If the UN cannot be reached, or your allowance is used up, you get the
  last saved copy of the same request, with a warning that gives its
  date. With `cache = FALSE`, or if no copy was saved, that is an error.
  An empty reply is no longer saved.
- [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md)
  has new columns `reporter_iso` and `partner_iso`.
- [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md)
  no longer has the argument `cache`. The list comes with the package.

### Fixes

- When the UN refuses a request, its own explanation is shown. A used-up
  allowance was reported as a bad key.
- The key goes in a header, not in the web address, and
  [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md)
  no longer prints it.
- [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md)
  deletes only files that comtrade saved. If you had pointed
  `options(comtrade.cache_dir = )` at a folder that held your own work,
  it deleted every `.rds` file there. The default folder was never
  affected.
- The package now needs httr2 1.2.2, jsonlite and rlang.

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
  for goods, `ct_services()` for services.
- Reference tables:
  [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md),
  [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md),
  `ct_available()`.
- Trade analytics:
  [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md),
  [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md),
  [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md),
  [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md),
  [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md),
  `ct_growth()`, `ct_share()`, `ct_compare()`.
- Classification concordance: `ct_concordance()` with built-in
  HS/SITC/BEC mapping.
- Key management:
  [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md),
  [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md).
- Works without an API key (preview endpoint). Free key available for
  full access.
- 16 exported functions, 5 dependencies (cli, httr2, stats, tools,
  utils).
