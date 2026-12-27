# Compare countries' trade

Exports, imports and the balance of several countries, and for a product
their revealed comparative advantage (see
[`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md)).

## Usage

``` r
ct_compare(reporters, commodity = "TOTAL", year = NULL, cache = TRUE)
```

## Arguments

- reporters:

  Two countries or more, as ISO 3-letter codes.

- commodity:

  One product code. `"TOTAL"` (the default) is all goods.

- year:

  One year. `NULL` (the default) is the last year they have all
  reported.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with a row for each country and columns `reporter` (as you
gave it), `reporter_desc`, `exports`, `imports` and `balance` (US
dollars), and `rca`, which is 1 for total trade. Figures a country did
not report are missing.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # Trade in vehicles
  ct_compare(c("GBR", "DEU", "FRA"), commodity = "87", year = 2023)
})
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   reporter  reporter_desc      exports      imports      balance    rca
#> 1      GBR United Kingdom  50323592758  90369060726 -40045467969 1.1690
#> 2      DEU        Germany 297611572901 160693032316 136918540585 2.1055
#> 3      FRA         France  61023089490  88339693939 -27316604449 1.1187
options(op)
# }
```
