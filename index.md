# comtrade

[![CRAN
status](https://www.r-pkg.org/badges/version/comtrade)](https://CRAN.R-project.org/package=comtrade)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/comtrade)](https://CRAN.R-project.org/package=comtrade)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/comtrade)](https://CRAN.R-project.org/package=comtrade)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

**comtrade** downloads international trade data from the [United Nations
Comtrade](https://comtrade.un.org/) database and works out the usual
indicators: trade balances, revealed comparative advantage,
concentration, growth and world shares.

Around 200 countries and areas report their trade to the UN by partner
and product. The database covers goods from 1962, by year and for many
countries by month, down to six-digit Harmonised System (HS) products.
It has services for some countries from 2000.

``` r

install.packages("comtrade")
```

You don’t need an account or a key. A free key makes large requests
faster: see [below](#a-free-key).

## Trade between countries

``` r

library(comtrade)

# US trade in goods with Mexico
us <- ct_trade("USA", partner = "MEX", year = 2023)
us[c("reporter_desc", "partner_desc", "flow_desc", "commodity_desc", "year", "trade_value_usd")]
#>   reporter_desc partner_desc flow_desc  commodity_desc year trade_value_usd
#> 1           USA       Mexico    Export All Commodities 2023    323227903905
#> 2           USA       Mexico    Import All Commodities 2023    480050580531
```

Countries are ISO 3-letter codes. The UN has its own numbers for some of
them (842 for the United States, 251 for France) and a different one
before and after a country split or merged. The package looks up the
right one for the year.

`partner = "all"` gives every partner, `reporter = "all"` every
reporting country, and `commodity = "AG4"` every four-digit product.
Without a key the UN sends at most 500 rows at a time and does not say
when it has left some out. The package splits large requests and checks
the result against the UN’s own count of rows.

``` r

# US goods balance with China
ct_balance("USA", partner = "CHN", year = 2020:2023)
#>   partner partner_desc year      exports      imports       balance
#> 1     156        China 2020 124648507633 457164215509 -332515707876
#> 2     156        China 2021 151065177394 541531352242 -390466174848
#> 3     156        China 2022 153837022415 575688091172 -421851068757
#> 4     156        China 2023 147805519996 448017376384 -300211856388
```

## Products and partners

``` r

# Australia's largest exports
ct_top_products("AUS", year = 2023, n = 5)
#>   commodity_code
#> 1             27
#> 2             26
#> 3             71
#> 4             10
#> 5             25
#>                                                                                                                                                commodity_desc
#> 1                                                        Mineral fuels, mineral oils and products of their distillation; bituminous substances; mineral waxes
#> 2                                                                                                                                          Ores, slag and ash
#> 3 Natural, cultured pearls; precious, semi-precious stones; precious metals, metals clad with precious metal, and articles thereof; imitation jewellery; coin
#> 4                                                                                                                                                     Cereals
#> 5                                                                                         Salt; sulphur; earths, stone; plastering materials, lime and cement
#>          value share_pct rank
#> 1 129171296046     34.98    1
#> 2 103636755026     28.07    2
#> 3  20060925273      5.43    3
#> 4  12863411422      3.48    4
#> 5  12815697510      3.47    5

# And where they go
ct_top_partners("AUS", year = 2023, n = 5)
#>   partner  partner_desc        value share_pct rank
#> 1     156         China 120219456120     32.56    1
#> 2     899    Areas, nes  63868434018     17.30    2
#> 3     392         Japan  36190353028      9.80    3
#> 4     410 Rep. of Korea  20904849458      5.66    4
#> 5     699         India  16177355222      4.38    5
```

“Areas, nes” is trade with no partner named. Australia does not say
where some of its gas goes.

[`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
searches the UN’s product codes:

``` r

ct_commodities("lithium", level = 6)
#>     code
#> 1 282520
#> 2 283691
#> 3 283699
#> 4 284530
#> 5 290433
#> 6 850650
#> 7 850680
#> 8 850760
#> 9 850780
#>                                                                                                                                                              description
#> 1                                                                                                                                            Lithium oxide and hydroxide
#> 2                                                                                                                                          Carbonates; lithium carbonate
#> 3                                                                                             Carbonates; n.e.c. in heading no. 2836 and other than lithium or strontium
#> 4                                                                                                                        Lithium enriched in lithium-6 and its compounds
#> 5                                                                            Derivatives of hydrocarbons; lithium perfluorooctane sulphonate, whether or not halogenated
#> 6                                                                                                                                  Cells and batteries; primary, lithium
#> 7                                                        Cells and batteries; primary, (other than manganese dioxide, mercuric oxide, silver oxide, lithium or air-zinc)
#> 8                                                                Electric accumulators; lithium-ion, including separators, whether or not rectangular (including square)
#> 9 Electric accumulators; other than lead-acid, nickel-cadmium, nickel-metal hydride and lithium-ion, including separators, whether or not rectangular (including square)
#>   level parent
#> 1     6   2825
#> 2     6   2836
#> 3     6   2836
#> 4     6   2845
#> 5     6   2904
#> 6     6   8506
#> 7     6   8506
#> 8     6   8507
#> 9     6   8507
```

## Indicators

``` r

# What does Australia export relatively more of than the world does?
rca <- ct_rca("AUS", year = 2023)
head(rca[c("commodity_code", "commodity_desc", "reporter_value", "world_value", "rca")], 5)
#>   commodity_code                                                      commodity_desc
#> 1             26                                                  Ores, slag and ash
#> 2             25 Salt; sulphur; earths, stone; plastering materials, lime and cement
#> 3             51   Wool, fine or coarse animal hair; horsehair yarn and woven fabric
#> 4             10                                                             Cereals
#> 5             78                                           Lead and articles thereof
#>   reporter_value  world_value     rca
#> 1   103636755026 320097974539 19.9851
#> 2    12815697510  64334997435 12.2962
#> 3     2000619020  11244091655 10.9828
#> 4    12863411422 152319370459  5.2129
#> 5      757601409   8972215425  5.2121

# How concentrated are its export markets?
ct_hhi("AUS", year = 2023)
#>   year  hhi concentration n_items top_item top_share_pct unspecified_pct
#> 1 2023 1554      moderate     211    China         32.56           17.86

# UK export growth
ct_growth("GBR", years = 2018:2023)
#>   year        value growth_yoy growth_cumulative index_100
#> 1 2018 490840363554         NA              0.00    100.00
#> 2 2019 468322416148      -4.59             -4.59     95.41
#> 3 2020 395692086586     -15.51            -19.38     80.62
#> 4 2021 470547786029      18.92             -4.13     95.87
#> 5 2022 543186045501      15.44             10.66    110.66
#> 6 2023 521207222955      -4.05              6.19    106.19
```

World totals add up the countries that have reported so far, so figures
for a recent year change as more do. Values are in current US dollars.

## Converting between classifications

[`ct_concordance()`](https://charlescoverdale.github.io/comtrade/reference/ct_concordance.md)
uses the UN’s own table linking HS, SITC (Revision 4) and Broad Economic
Categories (BEC, Revision 4). A chapter often spans several groups, so
you get each one, with the number of six-digit products in it.

``` r

# Rubber, HS chapter 40
ct_concordance("40", from = "HS", to = "SITC")
#>   from_code                   from_desc to_code
#> 1        40 Rubber and articles thereof       6
#> 2        40 Rubber and articles thereof       2
#> 3        40 Rubber and articles thereof       8
#>                                             to_desc products
#> 1 Manufactured goods classified chiefly by material       56
#> 2           Crude materials, inedible, except fuels       21
#> 3               Miscellaneous manufactured articles        3
```

## Things to know

- Exports are valued free on board and imports with insurance and
  freight, so one country’s exports to another rarely equal the other’s
  reported imports.
- Re-exports are counted in exports. `flow = "RX"` gives them alone,
  where a country reports them.
- A product that a country exports to nobody has no row, so an empty
  result can mean no trade. If a country has not reported at all, a
  warning says so.
- Taiwan’s trade is under “Other Asia, nes” (code 490) in the UN’s data.
  `"TWN"` gives you that.
- The Harmonised System starts in 1988. For earlier years use
  `classification = "SS"`.
- Many countries take a year or more to report. `ct_available("GBR")`
  lists what there is, and by default you get the last year reported.

## Functions

| Function | What it gives |
|----|----|
| [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md) | Goods trade by country, partner and product |
| [`ct_services()`](https://charlescoverdale.github.io/comtrade/reference/ct_services.md) | Services trade |
| [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md) | Exports less imports |
| [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md), [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md) | Largest products or partners, with shares |
| [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md) | Revealed comparative advantage (Balassa index) |
| [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md) | Concentration (Herfindahl-Hirschman index) |
| [`ct_growth()`](https://charlescoverdale.github.io/comtrade/reference/ct_growth.md) | Growth by year |
| [`ct_share()`](https://charlescoverdale.github.io/comtrade/reference/ct_share.md) | Share of world trade |
| [`ct_compare()`](https://charlescoverdale.github.io/comtrade/reference/ct_compare.md) | Several countries side by side |
| [`ct_concordance()`](https://charlescoverdale.github.io/comtrade/reference/ct_concordance.md) | HS, SITC and BEC codes matched |
| [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md), [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md) | Search products, list countries |
| [`ct_available()`](https://charlescoverdale.github.io/comtrade/reference/ct_available.md) | Years or months a country has reported |
| [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md), [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md) | Set a key, clear saved replies |

## A free key

Without a key each request is limited to 500 rows and one year, with a
few seconds between requests. A free key from the [UN’s developer
site](https://comtradedeveloper.un.org/) raises that to 100,000 rows and
12 years.

``` r

ct_set_key("your-key")
```

To keep it, run `file.edit("~/.Renviron")`, add the line
`COMTRADE_API_KEY=your-key` and restart R.

Replies are kept for 24 hours in
`tools::R_user_dir("comtrade", "cache")`. Use `cache = FALSE` for a
fresh copy.

## comtrade or comtradr?

[comtradr](https://docs.ropensci.org/comtradr/) is the established
package for the same service, reviewed by rOpenSci. It needs a key and
gives you the UN’s data with more of its options, such as mode of
transport and customs procedure. comtrade works without a key, and adds
the indicators and the classification table.

## Related packages

| Package | Data |
|----|----|
| [`ons`](https://github.com/charlescoverdale/ons) | UK trade from the Office for National Statistics |
| [`hmrc`](https://github.com/charlescoverdale/hmrc) | UK customs duties and tax receipts |
| [`readimf`](https://github.com/charlescoverdale/readimf) | IMF data, including trade between countries |
| [`readoecd`](https://github.com/charlescoverdale/readoecd) | OECD data, including current accounts |

## Source and licence

Data are from [UN Comtrade](https://comtrade.un.org/), under the UN’s
[terms](https://uncomtrade.org/docs/policy-on-use-and-re-dissemination/).
This package is not affiliated with or endorsed by the United Nations.
The code is under the MIT licence.

Found a problem? Please [open an
issue](https://github.com/charlescoverdale/comtrade/issues).
