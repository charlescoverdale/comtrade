# Largest trading partners

A country's exports or imports by partner, largest first, with the share
of its total.

## Usage

``` r
ct_top_partners(reporter, flow = "X", year = NULL, n = 20L, cache = TRUE)
```

## Arguments

- reporter:

  The country, as an ISO 3-letter code such as `"GBR"`.

- flow:

  `"X"` (exports, the default) or `"M"` (imports).

- year:

  One year from 1988. `NULL` (the default) is the last year reported.

- n:

  Number of rows to return. `Inf` returns all of them.

- cache:

  If `TRUE` (the default), keep the reply and use it again for a day.
  `FALSE` asks the UN again, and never uses a saved copy.

## Value

A data frame with columns `partner` (the UN's number), `partner_desc`,
`value` (US dollars), `share_pct` (per cent of all the country's exports
or imports) and `rank`.

## Details

Some trade has no country named, because it was not known or not
disclosed. It is under `Areas, nes` ("not elsewhere specified"),
`Bunkers`, `Free Zones` and `Special Categories`, and it can be large:
18 per cent of Australia's exports in 2023.

For imports, the partner is the country where the goods were made. A
country can be its own partner, when goods it exported come back.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # Where the UK's exports go
  ct_top_partners("GBR", year = 2023, n = 10)
})
#> Waiting 3s for throttling delay ■■■■■■■■■■                      
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>    partner         partner_desc       value share_pct rank
#> 1      842                  USA 71907676265     13.80    1
#> 2      276              Germany 39590607373      7.60    2
#> 3      528          Netherlands 36870866575      7.07    3
#> 4      757          Switzerland 35631872143      6.84    4
#> 5      156                China 34286412814      6.58    5
#> 6      251               France 29229533982      5.61    6
#> 7      372              Ireland 28637577676      5.49    7
#> 8       56              Belgium 20660193747      3.96    8
#> 9      899           Areas, nes 17934814974      3.44    9
#> 10     344 China, Hong Kong SAR 16152182456      3.10   10
options(op)
# }
```
