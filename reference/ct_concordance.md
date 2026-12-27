# Convert between product classifications

Finds the codes in one classification that match those in another: the
Harmonised System (HS), the Standard International Trade Classification
(SITC, Revision 4) and Broad Economic Categories (BEC, Revision 4).

## Usage

``` r
ct_concordance(code, from = "HS", to = "SITC", digits = NULL)
```

## Source

United Nations Statistics Division, HS-SITC-BEC correlation table 2022,
<https://unstats.un.org/unsd/econstats/classifications/econ>

## Arguments

- code:

  Codes to convert, as text, at any level: `"27"`, `"2709"` or
  `"270900"`.

- from, to:

  `"HS"`, `"SITC"` or `"BEC"`.

- digits:

  Digits of the codes to return. By default 2 for HS, and 1 for SITC and
  BEC.

## Value

A data frame with columns `from_code`, `from_desc`, `to_code`, `to_desc`
and `products`, the closest match first for each code.

## Details

The links are the UN's own, between six-digit HS products, SITC and BEC.
A chapter often spans several groups, so there is a row for each, with
the number of six-digit products in it. That is a count of products and
not of trade, so use it to see how clean a match is and not to share out
values.

HS codes are from the 2022 edition. A six-digit code that only an
earlier edition had is found there.

## Examples

``` r
# Most of chapter 27, mineral fuels, is SITC section 3
ct_concordance("27", from = "HS", to = "SITC")
#>   from_code
#> 1        27
#> 2        27
#>                                                                                              from_desc
#> 1 Mineral fuels, mineral oils and products of their distillation; bituminous substances; mineral waxes
#> 2 Mineral fuels, mineral oils and products of their distillation; bituminous substances; mineral waxes
#>   to_code                                         to_desc products
#> 1       3 Mineral fuels, lubricants and related materials       41
#> 2       2         Crude materials, inedible, except fuels        2

# Crude oil, in full
ct_concordance("270900", from = "HS", to = "SITC", digits = 4)
#>   from_code
#> 1    270900
#>                                                                from_desc
#> 1 Oils; petroleum oils and oils obtained from bituminous minerals, crude
#>   to_code                                                          to_desc
#> 1    3330 Petroleum oils and oils obtained from bituminous minerals, crude
#>   products
#> 1        1

# The chapters in SITC section 7, machinery and transport
ct_concordance("7", from = "SITC", to = "HS")
#>    from_code                         from_desc to_code
#> 1          7 Machinery and transport equipment      84
#> 2          7 Machinery and transport equipment      85
#> 3          7 Machinery and transport equipment      87
#> 4          7 Machinery and transport equipment      88
#> 5          7 Machinery and transport equipment      89
#> 6          7 Machinery and transport equipment      86
#> 7          7 Machinery and transport equipment      90
#> 8          7 Machinery and transport equipment      73
#> 9          7 Machinery and transport equipment      63
#> 10         7 Machinery and transport equipment      96
#>                                                                                                                                                                                                                 to_desc
#> 1                                                                                                                                         Machinery and mechanical appliances, boilers, nuclear reactors; parts thereof
#> 2                                   Electrical machinery and equipment and parts thereof; sound recorders and reproducers; television image and sound recorders and reproducers, parts and accessories of such articles
#> 3                                                                                                                              Vehicles; other than railway or tramway rolling stock, and parts and accessories thereof
#> 4                                                                                                                                                                               Aircraft, spacecraft, and parts thereof
#> 5                                                                                                                                                                                  Ships, boats and floating structures
#> 6  Railway, tramway locomotives, rolling-stock and parts thereof; railway or tramway track fixtures and fittings and parts thereof; mechanical (including electro-mechanical) traffic signalling equipment of all kinds
#> 7                                                                                     Optical, photographic, cinematographic, measuring, checking, medical or surgical instruments and apparatus; parts and accessories
#> 8                                                                                                                                                                                                Iron or steel articles
#> 9                                                                                                                                       Textiles, made up articles; sets; worn clothing and worn textile articles; rags
#> 10                                                                                                                                                                                  Miscellaneous manufactured articles
#>    products
#> 1       536
#> 2       286
#> 3        96
#> 4        25
#> 5        25
#> 6        23
#> 7        14
#> 8         3
#> 9         1
#> 10        1
```
