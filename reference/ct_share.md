# Share of world trade

A country's share of world exports or imports of a product.

## Usage

``` r
ct_share(reporter, commodity = "TOTAL", flow = "X", year = NULL, cache = TRUE)
```

## Arguments

- reporter:

  ISO 3-letter code of the reporting country, such as `"GBR"`.

- commodity:

  Product codes, one or more. `"TOTAL"` (the default) is all goods.

- flow:

  `"X"` (exports, the default) or `"M"` (imports).

- year:

  One year. `NULL` (the default) is the last year reported.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with columns `commodity_code`, `reporter_value` and
`world_value` (US dollars), `share_pct` and `commodity_desc`, highest
share first.

## Details

The world is the sum over the countries that have reported for the year,
so shares for a recent year fall as more report.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # Australia's share of world iron ore exports
  ct_share("AUS", commodity = "2601", year = 2023)
})
#> Waiting 3s for throttling delay ■■■■■■■■■■                      
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■                   
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   commodity_code reporter_value  world_value share_pct
#> 1           2601    90296062550 160401285786   56.2939
#>                                               commodity_desc
#> 1 Iron ores and concentrates; including roasted iron pyrites
options(op)
# }
```
