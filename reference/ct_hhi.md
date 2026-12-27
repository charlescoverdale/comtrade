# Trade concentration

The Herfindahl-Hirschman index of a country's exports or imports, by
partner or by product: the sum of the squared percentage shares. It runs
from near 0 (spread evenly over many) to 10,000 (all with one).

## Usage

``` r
ct_hhi(
  reporter,
  flow = "X",
  year = NULL,
  by = c("partner", "product"),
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

  One year or more. `NULL` (the default) is the last year reported.

- by:

  `"partner"` (the default) or `"product"`.

- level:

  Digits of the Harmonised System for `by = "product"`: `2`, `4` or `6`.
  An index is higher with fewer digits, so compare like with like.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with a row for each year and columns `year`, `hhi`,
`concentration` (`"low"`, `"moderate"` or `"high"`), `n_items`,
`top_item`, `top_share_pct` and `unspecified_pct`.

## Details

`concentration` uses the cut-offs of 1,500 and 2,500 from the 2010 US
merger guidelines. They were made for markets, so take them as a rough
guide.

Trade with no partner or product named counts as if it were one more
partner or product, which can raise the index. `unspecified_pct` says
how much there is.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  ct_hhi("AUS", year = 2023)
})
#> Waiting 3s for retry backoff ■■■■■■■■■■                      
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■      
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   year  hhi concentration n_items top_item top_share_pct unspecified_pct
#> 1 2023 1554      moderate     211    China         32.56           17.86
options(op)
# }
```
