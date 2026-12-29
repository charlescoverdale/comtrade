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
  by = "partner",
  level = 2L,
  cache = TRUE
)
```

## Arguments

- reporter:

  The country, as an ISO 3-letter code such as `"GBR"`.

- flow:

  `"X"` (exports, the default) or `"M"` (imports).

- year:

  Years from 1988. `NULL` (the default) is the last year reported.

- by:

  `"partner"` (the default) or `"product"`.

- level:

  Digits of the Harmonised System for `by = "product"`: `2` (the
  default), `4` or `6`. The index is higher with fewer digits, so
  compare like with like.

- cache:

  If `TRUE` (the default), keep the reply and use it again for a day.
  `FALSE` asks the UN again, and never uses a saved copy.

## Value

A data frame with a row for each year and columns `year`, `hhi`,
`concentration` (`"low"`, `"moderate"` or `"high"`), `n_items` (number
of partners or products), `top_item`, `top_share_pct` and
`unspecified_pct`.

## Details

`concentration` uses the cut-offs of the US merger guidelines of 2023:
`"moderate"` from 1,000 to 1,800, `"low"` below that and `"high"` above.
They were made for companies in a market, so take the label as a rough
guide. Version 0.1.2 used the cut-offs of the 2010 guidelines, 1,500 and
2,500. The index itself is not affected.

Trade with no partner or product named counts as if it were one more
partner or product, which can raise the index. `unspecified_pct` says
how much there is. It leaves out `Other Asia, nes`, which for most
countries is trade with Taiwan.

## References

US Department of Justice and Federal Trade Commission (2023). *Merger
Guidelines*, section 2.1. The cut-offs are on the department's page on
the [Herfindahl-Hirschman
index](https://www.justice.gov/atr/herfindahl-hirschman-index).

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  ct_hhi("AUS", year = 2023)
})
#> Waiting 3s for throttling delay ■■■■■■■■■■                      
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■            
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   year  hhi concentration n_items top_item top_share_pct unspecified_pct
#> 1 2023 1554      moderate     211    China         32.56           17.86
options(op)
# }
```
