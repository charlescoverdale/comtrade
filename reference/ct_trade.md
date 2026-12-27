# Goods trade between countries

Imports and exports of goods from the UN Comtrade database, by reporting
country, partner and product.

## Usage

``` r
ct_trade(
  reporter,
  partner = "0",
  commodity = "TOTAL",
  flow = c("X", "M"),
  year = NULL,
  frequency = "A",
  classification = "HS",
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

- commodity:

  Product codes as text: `"TOTAL"` (the default), a Harmonised System
  code of 2, 4 or 6 digits such as `"2709"` for crude oil, or `"AG2"`,
  `"AG4"` or `"AG6"` for every code with so many digits.
  [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
  searches the codes. SITC also has `"AG1"`, `"AG3"` and `"AG5"`, but
  many products stop short of five digits, so those rows do not add up
  to the total.

- flow:

  `"X"` (exports), `"M"` (imports), `"RX"` (re-exports) or `"RM"`
  (re-imports). Re-exports are part of exports and re-imports part of
  imports.

- year:

  Years from 1962. With monthly data also months, such as `202301`.
  `NULL` (the default) is the last year the country has reported.

- frequency:

  `"A"` (annual) or `"M"` (monthly). A year of monthly data is twelve
  requests without a key.

- classification:

  `"HS"` (Harmonised System, from 1988) or `"SS"` (SITC, from 1962),
  each in the edition the country used. A single edition is `"H0"` to
  `"H6"` or `"S1"` to `"S4"`, and `"B4"` or `"B5"` is Broad Economic
  Categories.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with a row for each reporter, partner, flow, product and
period:

- reporter, reporter_desc:

  UN code and name of the reporting country

- partner, partner_desc:

  UN code and name of the partner

- flow, flow_desc:

  Trade flow

- commodity_code, commodity_desc:

  Product

- year, period:

  Year, and the year or month (`"202301"`) as text

- trade_value_usd:

  Value in US dollars

- net_weight_kg:

  Net weight in kilograms, missing if not reported

- quantity, quantity_unit:

  Quantity in the unit for the product, missing if not reported

- reporter_iso, partner_iso:

  ISO 3-letter codes

No rows means that no trade was reported. A warning names any reporter
with none at all.

## Details

Exports are valued free on board and imports with insurance and freight,
so one country's exports to another rarely equal the other's reported
imports.

Without a key the UN sends at most 500 rows for one year at a time.
Larger requests are split and joined, which is slower. A free key raises
the limit: see
[`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md).

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # UK exports and imports of goods
  ct_trade("GBR", year = 2023)

  # US imports of crude oil from Saudi Arabia
  ct_trade("USA", partner = "SAU", commodity = "2709", flow = "M", year = 2023)
})
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■                 
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 2s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   reporter reporter_desc partner partner_desc flow flow_desc commodity_code
#> 1      842           USA     682 Saudi Arabia    M    Import           2709
#>                                                     commodity_desc year period
#> 1 Petroleum oils and oils obtained from bituminous minerals; crude 2023   2023
#>   trade_value_usd net_weight_kg    quantity quantity_unit reporter_iso
#> 1     10815650999   19984335714 19984335714            kg          USA
#>   partner_iso
#> 1         SAU
options(op)
# }
```
