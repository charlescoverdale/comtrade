# comtrade

Download what countries buy from and sell to each other into R, by
product and partner, from the United Nations Comtrade database.

## One trade, two figures

How much did the United States buy from China in 2023? The United States
says USD 448.0 billion. China says it sold USD 501.2 billion. Same
goods, same year, and the two are USD 53 billion apart.

Gaps like this are normal, and neither side has to be wrong. Every
shipment is counted twice, once by the country it leaves and once by the
country it enters, and the two [count
differently](https://uncomtrade.org/docs/bilateral-asymmetries/). The
buyer looks at where the goods were made. The seller looks at where they
were last known to be going. The buyer usually adds the cost of freight
and insurance, and the seller does not. Goods that leave in December can
arrive in January.

[UN Comtrade](https://comtrade.un.org/) holds both sides. Almost 200
countries report to it, by partner and by product, with annual figures
back to 1962. The data are free. Getting the right number out takes some
care:

- **Countries have the UN’s own numbers.** The United States is 842, not
  the 840 of the ISO standard. If you ask for 840 you get nothing, and
  no error
- **Products have codes, at several levels.** Crude oil is 2709. It is
  also part of 27, mineral fuels, and of the total. Add up the wrong
  rows and you count it three times
- **The world is a partner but not a reporter.** Ask for the world’s
  exports and you get nothing. You have to add up every country’s
- **Long replies are cut off.** Without a key you get the first 500
  rows, and nothing says that there were more

`comtrade` takes care of this. You get each trade once, and all of it,
or an error that says why not.

## How is this different from what already exists?

You can ask the UN yourself. For everything that Australia exported in
2023, by four-digit product, that looks like this:

``` r

# Without comtrade
url <- paste0("https://comtradeapi.un.org/public/v1/preview/C/A/HS?reporterCode=36&partnerCode=0",
              "&cmdCode=AG4&flowCode=X&period=2023")
nrow(jsonlite::fromJSON(url)$data)
#> [1] 500
```

That is where the reply was cut off. This is all of it:

``` r

# With comtrade
library(comtrade)
products <- ct_top_products("AUS", year = 2023, level = 4, n = Inf)
nrow(products)
#> [1] 1194
```

Other packages on CRAN work with trade data too:

- [comtradr](https://CRAN.R-project.org/package=comtradr) is the
  established package for UN Comtrade, reviewed by rOpenSci. It has more
  of the UN’s options, such as mode of transport, services and bulk
  files. It needs a key, which is free. Choose it if you need those
  options
- [tradestatistics](https://CRAN.R-project.org/package=tradestatistics)
  downloads from Open Trade Statistics, a different source
- [economiccomplexity](https://CRAN.R-project.org/package=economiccomplexity)
  works out complexity measures, and Balassa’s index, from data that you
  already have
- [concordance](https://CRAN.R-project.org/package=concordance) converts
  codes from one product classification to another

`comtrade` is for getting a figure quickly and being able to trust it.
It works without a key, checks each long answer against the UN’s own
count of rows, and has the few measures that are easy to get wrong.

## Installation

``` r

install.packages("comtrade")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/comtrade")
```

This page describes the development version. It has fewer functions than
the one on CRAN and corrects several of its results: see the
[changes](https://github.com/charlescoverdale/comtrade/blob/main/NEWS.md).

## Examples

### 1. How much does the United States buy from China?

Ask both of them. `flow` is `"M"` for imports and `"X"` for exports.

``` r

bought <- ct_trade("USA", partner = "CHN", flow = "M", year = 2010:2024)
sold <- ct_trade("CHN", partner = "USA", flow = "X", year = 2010:2024)

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(bought$year, bought$trade_value_usd / 1e9, type = "l", lwd = 2, col = "#1f4e79", ylim = c(0, 620),
     xlab = "", ylab = "USD billion")
title("Goods sold by China to the United States", adj = 0, font.main = 1)
lines(sold$year, sold$trade_value_usd / 1e9, lwd = 2, col = "#c0504d")
legend("bottomright", c("Reported by the United States", "Reported by China"),
       col = c("#1f4e79", "#c0504d"), lwd = 2, bty = "n")
```

![Line chart of US imports from China as reported by the United States
and by China, 2010 to 2024. The US figure is higher until 2020, and
China's is higher from 2021](reference/figures/README-mirror-1.png)

In 2010 the United States reported USD 99 billion more than China did.
Since 2021 it has reported less. Freight costs and goods that travel by
way of Hong Kong help to explain the first gap. They can’t explain the
second. A [Federal Reserve
note](https://www.federalreserve.gov/econres/notes/feds-notes/did-the-us-bilateral-goods-deficit-with-china-increase-or-decrease-during-the-us-china-trade-conflict-20210621.html)
on the years to 2020 puts most of the change down to US importers who
reported less, to avoid the new tariffs.

So the choice of reporter can change the size of a trend, and it is
worth saying which one you used. If you compare with the [US Census
Bureau](https://www.census.gov/foreign-trade/balance/c5700.html), its
USD 427 billion for 2023 is the same trade without freight and
insurance.

### 2. What does Australia sell to the world?

``` r

head(products, 5)
#>  commodity_code                         commodity_desc       value share_pct rank
#>            2601 Iron ores and concentrates; including  90296062550     24.45    1
#>            2701 Coal; briquettes, ovoids and similar s 67642290603     18.32    2
#>            2711 Petroleum gases and other gaseous hydr 50935619705     13.79    3
#>            7108 Gold (including gold plated with plati 18827483972      5.10    4
#>            2530 Mineral substances not elsewhere speci 12672057856      3.43    5
```

`level` sets the detail: 2, 4 or 6 digits. `share_pct` is the share of
the total that Australia reported, not of the rows you see.

Iron ore, coal and gas make up 57 per cent of its exports. To find the
code of another product, search for it with `ct_commodities("lithium")`.

### 3. Who buys it?

``` r

ct_top_partners("AUS", year = 2023, n = 5)
#>  partner  partner_desc        value share_pct rank
#>      156         China 120219456120     32.56    1
#>      899    Areas, nes  63868434018     17.30    2
#>      392         Japan  36190353028      9.80    3
#>      410 Rep. of Korea  20904849458      5.66    4
#>      699         India  16177355222      4.38    5
```

China takes 33 per cent. The second line is not a country. “Areas, nes”
is short for areas not elsewhere specified. Countries use it for small
trades, when they don’t know who the buyer was, and sometimes [to
protect a company’s
information](https://uncomtrade.org/docs/areas-not-elsewhere-specified/).

### 4. Does Australia depend on fewer buyers than it used to?

[`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md)
gives the Herfindahl-Hirschman index: 10,000 if everything goes to one
buyer, and close to 0 if it is spread evenly over many.

``` r

hhi <- ct_hhi("AUS", year = seq(2003, 2023, by = 5))
hhi
#>  year  hhi concentration n_items top_item top_share_pct unspecified_pct
#>  2003  714           low     216    Japan         18.24            1.14
#>  2008  958           low     218    Japan         22.87            1.31
#>  2013 1608      moderate     211    China         34.63           12.86
#>  2018 1413      moderate     213    China         29.13           19.35
#>  2023 1554      moderate     211    China         32.56           17.86
```

Yes. The index has doubled since 2003, and the largest buyer is now
China, not Japan. The last column is a warning, though: in 2023 no
country was named for 18 per cent of exports. “Areas, nes” counts as if
it were one buyer. If it were really a great many small ones, the index
would be about 1,250: still a clear rise, but not a doubling.

`concentration` goes by the US merger guidelines of 2023, which call
1,000 to 1,800 moderate.

### 5. What is Australia unusually good at selling?

A big export is not always a speciality: every rich country sells
machines. Balassa’s index of revealed comparative advantage divides a
product’s share of a country’s exports by its share of the world’s.
Above 1, the country sells more of it than you would expect.

``` r

rca <- ct_rca("AUS", year = 2023)
top <- rca[8:1, ]

names <- vapply(strwrap(top$commodity_desc, 40, simplify = FALSE), paste, "", collapse = "\n")

par(mar = c(4, 18, 2.5, 2), las = 1)
bars <- barplot(top$rca, horiz = TRUE, col = "#1f4e79", border = NA, xlim = c(0, 22),
                xlab = "Times the world's share")
title("Australia's specialities, 2023", adj = 0, font.main = 1)
axis(2, bars, names, tick = FALSE, cex.axis = 0.9)
abline(v = 1, lty = 2)
```

![Bar chart of the eight product chapters in which Australia has the
highest revealed comparative advantage in 2023. Ores are first, at 20
times the world share](reference/figures/README-rca-1.png)

Ores are 20 times as important to Australia as to the world. Coal and
gas bring in more money, but many countries sell fuel, so their index is
only 2.7.

## Functions

### Trade figures

| Function | Description |
|----|----|
| [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md) | Exports and imports by country, partner, product and year or month |
| [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md) | Exports less imports |
| [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md) | The products that a country trades most, with their shares |
| [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md) | The countries that it trades most with, with their shares |

### Indicators

| Function | Description |
|----|----|
| [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md) | Revealed comparative advantage: in which products does a country specialise? |
| [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md) | Herfindahl-Hirschman index: how concentrated are its partners or products? |

### Codes

| Function | Description |
|----|----|
| [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md) | Search the product codes. Works offline |
| [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md) | The countries that report, with their codes. Works offline |

### Key and saved replies

| Function | Description |
|----|----|
| [`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md) | Use a key, for faster and larger requests |
| [`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md) | Delete the replies that the package has saved |

### Good to know

- **A key is optional.** Without one, a long request is split into many
  short ones, a few seconds apart, and after too many the UN asks you to
  wait, which can take half an hour. A free key from the [UN’s developer
  site](https://comtradedeveloper.un.org/) allows 100,000 rows at a
  time. To keep it, add the line `COMTRADE_API_KEY=your-key` to your
  `.Renviron` file
- **Many weights and quantities are the UN’s estimates,** worked out
  from the value. The columns `weight_estimated` and
  `quantity_estimated` say which
- **Missing is not zero.** A warning names the countries, partners,
  flows and products that have no figure. Some are elsewhere: South
  Africa before 2000 is in the Southern African Customs Union, `"711"`,
  and the warning says so. Countries can take a year or more, so by
  default you get the last year that yours has reported
- **Don’t add the world to its parts.** `partner = "all"` has a row for
  each partner and one for the world, which is partner 0
- **World totals** are the sum of the countries that have reported so
  far. For recent years they grow as more do
- **Re-exports are part of exports.** `flow = "RX"` gives them alone,
  where a country reports them
- **Taiwan** is “Other Asia, nes” in the UN’s data. `"TWN"` gives you
  that
- **Before 1988** the Harmonised System did not exist. Use
  `classification = "SITC"`
- **Values are in US dollars of the year,** with no allowance for
  inflation
- **Saved replies.** Replies are kept for a day in
  `tools::R_user_dir("comtrade", "cache")`. If the UN can’t be reached
  you get an older one, with a warning and its date. `cache = FALSE`
  always asks again

## Academic references

- Balassa, B. (1965). Trade liberalisation and “revealed” comparative
  advantage. *The Manchester School*, 33(2), 99-123.
  [doi:10.1111/j.1467-9957.1965.tb00050.x](https://doi.org/10.1111/j.1467-9957.1965.tb00050.x).
  The source of the index in
  [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md).
- Laursen, K. (2015). Revealed comparative advantage and the
  alternatives as measures of international specialization. *Eurasian
  Business Review*, 5(1), 99-115.
  [doi:10.1007/s40821-015-0017-1](https://doi.org/10.1007/s40821-015-0017-1).
  Compares Balassa’s index with others, and argues for adjusting it so
  that it is symmetric around its neutral value.
- Gaulier, G. and Zignago, S. (2010). BACI: International trade database
  at the product-level (the 1994-2007 version). CEPII Working Paper
  2010-23.
  [doi:10.2139/ssrn.1994500](https://doi.org/10.2139/ssrn.1994500). How
  to turn the two figures for each trade into one. CEPII publishes the
  result, so start there if you need a single figure for every pair of
  countries.
- Hummels, D. and Lugovskyy, V. (2006). Are matched partner trade
  statistics a usable measure of transportation costs? *Review of
  International Economics*, 14(1), 69-86.
  [doi:10.1111/j.1467-9396.2006.00561.x](https://doi.org/10.1111/j.1467-9396.2006.00561.x).
  Why the gap between the two figures does not tell you the cost of
  transport.

## Related packages

| Package | What it adds |
|----|----|
| [ons](https://github.com/charlescoverdale/ons) | UK trade from the Office for National Statistics, with other UK statistics |
| [readimf](https://github.com/charlescoverdale/readimf) | Any dataset of the International Monetary Fund, such as the World Economic Outlook |
| [readoecd](https://github.com/charlescoverdale/readoecd) | GDP, inflation, unemployment and tax revenue for the OECD’s 38 members |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Converts amounts of money from the prices of one year to those of another |

## Licence

The package is under the MIT licence. The data are not: they belong to
the United Nations. Its
[terms](https://uncomtrade.org/docs/policy-on-comtrade-data-use/) let
you use them inside your own organisation, and ask you to cite “UN
Comtrade” as the source. You can also publish charts, a few tables and
your own analysis without asking. To pass on the data themselves, read
the [rules](https://uncomtrade.org/docs/re-dissemination-of-data/)
first: from 100,000 records you may need a licence, and for a paid data
service you may need one for fewer. This package is not affiliated with
or endorsed by the United Nations.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/comtrade/issues).

## Keywords

UN Comtrade, international trade, exports, imports, trade balance,
bilateral trade, mirror statistics, Harmonised System, HS codes, SITC,
revealed comparative advantage, Balassa index, Herfindahl-Hirschman
index, trade concentration
