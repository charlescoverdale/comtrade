# Countries and areas

The UN's codes for the countries and areas that report trade.

## Usage

``` r
ct_reporters(cache = TRUE)
```

## Arguments

- cache:

  No longer used. The list comes with the package.

## Value

A data frame with columns `code` (UN number), `iso3`, `name`,
`is_group`, and `from` and `to`, the first and last years of a code that
is limited to a period.

## Details

The UN uses its own number for some countries: 842 for the United
States, 251 for France, 699 for India, 757 for Switzerland and 579 for
Norway. The functions in this package take ISO 3-letter codes and look
up the number. Countries that have split or merged have a code for each
period, and the one for the year asked for is used.

## Examples

``` r
head(ct_reporters())
#>   code iso3        name is_group from to
#> 1    4  AFG Afghanistan    FALSE   NA NA
#> 2    8  ALB     Albania    FALSE   NA NA
#> 3   12  DZA     Algeria    FALSE   NA NA
#> 4   20  AND     Andorra    FALSE   NA NA
#> 5   24  AGO      Angola    FALSE   NA NA
#> 6  660  AIA    Anguilla    FALSE 1981 NA

# Germany before and after 1990
subset(ct_reporters(), iso3 == "DEU")
#>    code iso3                           name is_group from   to
#> 82  280  DEU Fed. Rep. of Germany (...1990)    FALSE   NA 1990
#> 92  276  DEU                        Germany    FALSE 1991   NA
```
