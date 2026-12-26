# Largest traded products

A country's exports or imports by product, largest first, with the share
of its total trade.

## Usage

``` r
ct_top_products(
  reporter,
  flow = "X",
  year = NULL,
  n = 20L,
  level = 2L,
  cache = TRUE
)
```

## Arguments

- reporter:

  ISO 3-letter code of the reporting country, such as `"GBR"`.

- flow:

  `"X"` (exports, the default) or `"M"` (imports).

- year:

  One year. `NULL` (the default) is the last year reported.

- n:

  Number of products to return.

- level:

  Digits of the Harmonised System: `2` (the default, 97 chapters), `4`
  or `6`. Without a key, level 6 takes about 15 requests.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with columns `commodity_code`, `commodity_desc`, `value`
(US dollars), `share_pct` (percent of all the country's exports or
imports) and `rank`. Chapter 99 is trade the country did not assign to a
product.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # Australia's five largest exports
  ct_top_products("AUS", year = 2023, n = 5)
})
#>   commodity_code
#> 1             27
#> 2             26
#> 3             71
#> 4             10
#> 5             25
#>                                                                                                                                                commodity_desc
#> 1                                                        Mineral fuels, mineral oils and products of their distillation; bituminous substances; mineral waxes
#> 2                                                                                                                                          Ores, slag and ash
#> 3 Natural, cultured pearls; precious, semi-precious stones; precious metals, metals clad with precious metal, and articles thereof; imitation jewellery; coin
#> 4                                                                                                                                                     Cereals
#> 5                                                                                         Salt; sulphur; earths, stone; plastering materials, lime and cement
#>          value share_pct rank
#> 1 129171296046     34.98    1
#> 2 103636755026     28.07    2
#> 3  20060925273      5.43    3
#> 4  12863411422      3.48    4
#> 5  12815697510      3.47    5
options(op)
# }
```
