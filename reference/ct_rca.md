# Revealed comparative advantage

The Balassa index: a product's share of a country's exports, divided by
its share of world exports. Above 1, the country exports relatively more
of the product than the world does.

## Usage

``` r
ct_rca(reporter, year = NULL, level = 2L, cache = TRUE)
```

## Arguments

- reporter:

  ISO 3-letter code of the reporting country, such as `"GBR"`.

- year:

  One year. `NULL` (the default) is the last year reported.

- level:

  Digits of the Harmonised System: `2` (the default, 97 chapters), `4`
  or `6`. Without a key, level 6 takes about 15 requests.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with a row for each product and columns `commodity_code`,
`commodity_desc`, `reporter_value` and `world_value` (US dollars),
`reporter_share` and `world_share` (from 0 to 1), `rca` and
`has_advantage`, highest index first.

## Details

World exports are the sum over the countries that have reported for the
year, so figures for a recent year change as more report. The UN takes
about half a minute to add them up.

## References

Balassa, B. (1965). Trade liberalisation and "revealed" comparative
advantage. *The Manchester School*, 33(2), 99-123.
[doi:10.1111/j.1467-9957.1965.tb00050.x](https://doi.org/10.1111/j.1467-9957.1965.tb00050.x)

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  rca <- ct_rca("AUS", year = 2023)
  head(rca[rca$has_advantage, ])
})
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■            
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■                   
#> Waiting 3s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   commodity_code
#> 1             26
#> 2             25
#> 3             51
#> 4             10
#> 5             78
#> 6             02
#>                                                        commodity_desc
#> 1                                                  Ores, slag and ash
#> 2 Salt; sulphur; earths, stone; plastering materials, lime and cement
#> 3   Wool, fine or coarse animal hair; horsehair yarn and woven fabric
#> 4                                                             Cereals
#> 5                                           Lead and articles thereof
#> 6                                          Meat and edible meat offal
#>   reporter_value  world_value reporter_share  world_share     rca has_advantage
#> 1   103636755026 320097974539    0.280679568 0.0140444714 19.9851          TRUE
#> 2    12815697510  64334997435    0.034708771 0.0028227327 12.2962          TRUE
#> 3     2000619020  11244091655    0.005418279 0.0004933406 10.9828          TRUE
#> 4    12863411422 152319370459    0.034837995 0.0066830946  5.2129          TRUE
#> 5      757601409   8972215425    0.002051813 0.0003936608  5.2121          TRUE
#> 6    11791322047 159273498708    0.031934454 0.0069882107  4.5698          TRUE
options(op)
# }
```
