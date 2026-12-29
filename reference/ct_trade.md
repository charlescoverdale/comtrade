# Goods trade between countries

Exports and imports of goods as each country reports them, by partner
and product.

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
  as `"GBR"`, or the UN's numbers. `"all"` is every country, without the
  totals the UN has for the EU and ASEAN.

- partner:

  The country traded with, or several. `"0"` (the default) or `"world"`
  is the total over all partners. `"all"` gives every partner and also a
  row for the world, so do not add them up.

- commodity:

  Product codes as text: `"TOTAL"` (the default), a Harmonised System
  code of 2, 4 or 6 digits such as `"2709"` for crude oil, or `"AG2"`,
  `"AG4"` or `"AG6"` for every code with so many digits.
  [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
  searches the codes. Codes of different lengths overlap, so do not add
  them up.

- flow:

  `"X"` (exports), `"M"` (imports), `"RX"` (re-exports) or `"RM"`
  (re-imports). Re-exports are part of exports, and re-imports part of
  imports.

- year:

  Years from 1962. For monthly data also months, such as `202301`.
  `NULL` (the default) is the last year that all the countries have
  reported.

- frequency:

  `"A"` (annual) or `"M"` (monthly). The months do not always add up to
  the year, because countries revise them separately. Without a key, a
  year of monthly data takes twelve requests.

- classification:

  `"HS"` (Harmonised System, from 1988), `"SITC"` (Standard
  International Trade Classification, from 1962) or `"BEC"` (Broad
  Economic Categories, Revision 4, from 1995). HS and SITC give each
  country's data in the edition it used. `"S1"` to `"S4"` is one
  revision of SITC, and `"B5"` is BEC Revision 5, but the UN has each
  for some years only.

- cache:

  If `TRUE` (the default), keep the reply and use it again for a day.
  `FALSE` asks the UN again, and never uses a saved copy.

## Value

A data frame with a row for each reporter, partner, flow, product and
period:

- reporter, reporter_desc:

  The UN's number and name for the reporting country

- partner, partner_desc:

  The same for the partner. 0 is the world

- flow, flow_desc:

  Trade flow

- commodity_code, commodity_desc:

  Product

- year, period:

  Year, and the year or month (`"202301"`) as text

- trade_value_usd:

  Value in US dollars of the time

- net_weight_kg:

  Net weight in kilograms

- quantity, quantity_unit:

  Quantity in the unit for the product

- reporter_iso, partner_iso:

  ISO 3-letter codes

- weight_estimated, quantity_estimated:

  `TRUE` if the country did not report it and the UN put in an estimate

The UN keeps no row where there was no trade. A warning names the
countries, partners, flows, products and years that you asked for and
that have no row.

## Details

Every trade is reported twice: as an export by one country and as an
import by the other. The two figures rarely agree. Most countries value
exports at their own border and imports with the freight and insurance
it took to bring them in. Exports go by the last known destination, and
imports by where the goods were made. Some countries value imports
without freight and insurance. In 2023 they included Canada, Mexico and
South Africa.

Without a key the UN sends at most 500 rows for one year at a time, and
does not say when it has left some out. This function splits larger
requests, and stops if the rows it gets do not match the UN's own count.
A free key raises the limit: see
[`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md).

## Weights and quantities

Many are the UN's estimates, not reports: more than half of the weights
in the first 500 rows of China's exports of machinery for 2023. The UN
works many of them out from the value and a standard price, so a price
per kilogram based on them says nothing new. Leave out the rows where
`weight_estimated` or `quantity_estimated` is `TRUE`. Where there is
neither a report nor an estimate, the figure is missing.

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
#> Waiting 3s for throttling delay ■■■■■■■■■■                      
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■                   
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 4s for throttling delay ■■■■■■■■                        
#> Waiting 4s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■   
#> Waiting 4s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   reporter reporter_desc partner partner_desc flow flow_desc commodity_code
#> 1      842           USA     682 Saudi Arabia    M    Import           2709
#>                                                     commodity_desc year period
#> 1 Petroleum oils and oils obtained from bituminous minerals; crude 2023   2023
#>   trade_value_usd net_weight_kg    quantity quantity_unit reporter_iso
#> 1     10815650999   19984335714 19984335714            kg          USA
#>   partner_iso weight_estimated quantity_estimated
#> 1         SAU            FALSE              FALSE
options(op)
# }
```
