# Growth in trade

The value of a country's trade by year, with growth. Values are in
current US dollars, so growth includes changes in prices and exchange
rates.

## Usage

``` r
ct_growth(
  reporter,
  partner = "0",
  commodity = "TOTAL",
  flow = "X",
  years = NULL,
  cache = TRUE
)
```

## Arguments

- reporter:

  ISO 3-letter code of the reporting country, such as `"GBR"`.

- partner:

  The country traded with. `"0"` (the default) is the world.

- commodity:

  One product code. `"TOTAL"` (the default) is all goods.

- flow:

  `"X"` (exports, the default) or `"M"` (imports).

- years:

  Two years or more. `NULL` (the default) is the last five years
  reported.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with a row for each year reported and columns `year`,
`value` (US dollars), `growth_yoy` (percent change on the year before,
missing if that year is), `growth_cumulative` (percent change since the
first year) and `index_100` (first year = 100).

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  ct_growth("GBR", years = 2019:2023)
})
#> Waiting 3s for retry backoff ■■■■■■■■■■                      
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■     
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■           
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for retry backoff ■■■■■■■■■■                      
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   year        value growth_yoy growth_cumulative index_100
#> 1 2019 468322416148         NA              0.00    100.00
#> 2 2020 395692086586     -15.51            -15.51     84.49
#> 3 2021 470547786029      18.92              0.48    100.48
#> 4 2022 543186045501      15.44             15.99    115.99
#> 5 2023 521207222955      -4.05             11.29    111.29
options(op)
# }
```
