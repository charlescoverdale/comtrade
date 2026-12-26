# Services trade

Imports and exports of services from the UN Comtrade database, in the
Extended Balance of Payments Services classification (EBOPS).

## Usage

``` r
ct_services(
  reporter,
  partner = "0",
  service = "TOTAL",
  flow = c("X", "M"),
  year = NULL,
  cache = TRUE
)
```

## Arguments

- reporter:

  The country reporting the trade, or several: ISO 3-letter codes such
  as `"GBR"`, or the UN's numbers. `"all"` for every country.

- partner:

  The country traded with, or several. `"0"` (the default) or `"world"`
  is the total over all partners. `"all"` gives every partner, along
  with a row for the world, so do not add them up.

- service:

  EBOPS codes as text. `"TOTAL"` (the default) is all services,
  whichever edition a country uses.

- flow:

  `"X"` (exports) or `"M"` (imports).

- year:

  Years from 2000. `NULL` (the default) is the last year the country has
  reported.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with columns `reporter`, `reporter_desc`, `partner`,
`partner_desc`, `flow`, `flow_desc`, `service_code`, `service_desc`,
`year`, `trade_value_usd`, `reporter_iso` and `partner_iso`.

## Details

Fewer countries report services than goods, and later: the United
Kingdom's figures stop in 2019, for example. Codes changed with the 2010
edition of the classification, and some countries use a third set of
letters, so ask
[`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
with `classification = "EBOPS"` and check which code a country uses.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # German services exports and imports
  ct_services("DEU", year = 2023)
})
#>   reporter reporter_desc partner partner_desc flow flow_desc service_code
#> 1      276       Germany       0        World    X    Export            S
#> 2      276       Germany       0        World    M    Import            S
#>           service_desc year trade_value_usd reporter_iso partner_iso
#> 1 Total EBOPS Services 2023    442886545483          DEU         W00
#> 2 Total EBOPS Services 2023    512711629157          DEU         W00
options(op)
# }
```
