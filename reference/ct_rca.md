# Revealed comparative advantage

The Balassa index: a product's share of a country's exports, divided by
its share of world exports. Above 1, the country exports more of the
product than its size would suggest.

## Usage

``` r
ct_rca(reporter, year = NULL, level = 2L, cache = TRUE)
```

## Arguments

- reporter:

  The country, as an ISO 3-letter code such as `"GBR"`.

- year:

  One year from 1988. `NULL` (the default) is the last year reported.

- level:

  Digits of the Harmonised System: `2` (the default, 97 chapters), `4`
  or `6`. Level 6 takes about 25 requests, and some minutes.

- cache:

  If `TRUE` (the default), keep the reply and use it again for a day.
  `FALSE` asks the UN again, and never uses a saved copy.

## Value

A data frame with a row for each product that any country exports, and
columns `commodity_code`, `commodity_desc`, `reporter_value` and
`world_value` (US dollars), `reporter_share` and `world_share` (from 0
to 1), `rca` and `has_advantage` (`TRUE` if `rca` is above 1), highest
index first.

## Details

Balassa (1965) looked at manufactured goods only. This function takes
all goods.

World exports are the sum over the countries that have reported for the
year. The UN makes no estimate for the others. So for the last two or
three years the index changes as more countries report, and a message
says so. Some have stopped: in December 2026 the last year from Russia
was 2021 and from Bangladesh 2018. Bangladesh sells mostly clothes, so
without it the index for clothes is a little too high for every other
country.

For the European Union (`"EUR"`) the two shares do not match, and a
message says so. Its exports leave out trade between members. World
exports include it, as they add up the members one by one. Without that
trade in the total for 2023, the index of 39 of the 97 chapters would
move by more than a tenth, and that of meat would go from 0.92 to 1.07.
The same holds for ASEAN (`"R4"`), where it matters less: one chapter
would move by more than a tenth. Single countries, such as `"DEU"`, do
not have this problem.

At 4 and 6 digits, take care with codes that have changed. Countries
move to a new edition of the Harmonised System in different years. World
exports of a code that only one edition has are those of the countries
that use that edition, which makes the index too high. Every edition has
the same chapters (`level = 2`).

The index runs from 0 to far above 1, and 1 is not its middle. Laursen
(2015) suggests `(rca - 1) / (rca + 1)`, which runs from -1 to 1, before
you average it or use it in a regression.

## References

Balassa, B. (1965). Trade liberalisation and "revealed" comparative
advantage. *The Manchester School*, 33(2), 99-123.
[doi:10.1111/j.1467-9957.1965.tb00050.x](https://doi.org/10.1111/j.1467-9957.1965.tb00050.x)

Laursen, K. (2015). Revealed comparative advantage and the alternatives
as measures of international specialization. *Eurasian Business Review*,
5(1), 99-115.
[doi:10.1007/s40821-015-0017-1](https://doi.org/10.1007/s40821-015-0017-1)

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  rca <- ct_rca("AUS", year = 2023)
  head(rca[rca$has_advantage, ])
})
#> Waiting 2s for throttling delay ■■■■■■■■■■■■■■■                 
#> Waiting 2s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 3s for throttling delay ■■■■■■■■■■                      
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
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
#> 1   103636755026 320098002636    0.280679568 0.0140444704 19.9851          TRUE
#> 2    12815697510  64334997435    0.034708771 0.0028227323 12.2962          TRUE
#> 3     2000619020  11244091655    0.005418279 0.0004933405 10.9828          TRUE
#> 4    12863411422 152321523720    0.034837995 0.0066831880  5.2128          TRUE
#> 5      757601409   8972215425    0.002051813 0.0003936607  5.2121          TRUE
#> 6    11791322047 159273498708    0.031934454 0.0069882096  4.5698          TRUE
options(op)
# }
```
