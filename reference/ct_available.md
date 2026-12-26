# What a country has reported

The years or months for which a country has data in UN Comtrade.

## Usage

``` r
ct_available(reporter, cache = TRUE, type = "C", frequency = "A")
```

## Arguments

- reporter:

  ISO 3-letter code of the country, such as `"GBR"`.

- cache:

  If `TRUE` (the default), keep the reply for a day.

- type:

  `"C"` (goods, the default) or `"S"` (services).

- frequency:

  `"A"` (annual, the default) or `"M"` (monthly, goods only).

## Value

A data frame with columns `year`, `period` (year or month, as text),
`classification`, `type` and `frequency`, latest first. There is a row
for each classification the UN holds a period in, so most years have
several: use `unique(x$year)` to list the years. `H0` to `H6` are
editions of the Harmonised System, `S1` to `S4` revisions of SITC, and
`B4` and `B5` revisions of the Broad Economic Categories.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  head(ct_available("GBR"))
})
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   year period classification type frequency
#> 1 2025   2025             B4    C         A
#> 2 2025   2025             B5    C         A
#> 3 2025   2025             H6    C         A
#> 4 2025   2025             S4    C         A
#> 5 2024   2024             B4    C         A
#> 6 2024   2024             B5    C         A
options(op)
# }
```
