# Countries and areas

The UN's codes for the countries and areas that report their trade.

## Usage

``` r
ct_reporters()
```

## Value

A data frame with columns `code` (the UN's number), `iso3`, `name`,
`is_group` (`TRUE` for a group of countries), and `from` and `to`, the
first and last years of a code that covers only some years.

## Details

The functions in this package take ISO 3-letter codes, and look up the
UN's number for the year you ask for. That number is not always the ISO
one: it is 842 for the United States, 251 for France, 699 for India, 757
for Switzerland and 579 for Norway. A country that split or merged has a
number for each period. South Africa has none before 2000, when the UN
has the Southern African Customs Union, 711.

The code `EUR` is the European Union as one reporter. It counts trade
with the rest of the world only, not trade between members.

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
