# International trade data from UN Comtrade

Downloads the trade in goods that countries report to the United
Nations, and works out the usual measures from it:

## Details

- [`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md):
  exports and imports by country, partner, product and year or month

- [`ct_balance()`](https://charlescoverdale.github.io/comtrade/reference/ct_balance.md):
  exports less imports

- [`ct_top_products()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_products.md)
  and
  [`ct_top_partners()`](https://charlescoverdale.github.io/comtrade/reference/ct_top_partners.md):
  what a country trades, and with whom

- [`ct_rca()`](https://charlescoverdale.github.io/comtrade/reference/ct_rca.md):
  what it exports more of than the rest of the world

- [`ct_hhi()`](https://charlescoverdale.github.io/comtrade/reference/ct_hhi.md):
  how much it depends on a few partners or products

- [`ct_commodities()`](https://charlescoverdale.github.io/comtrade/reference/ct_commodities.md)
  and
  [`ct_reporters()`](https://charlescoverdale.github.io/comtrade/reference/ct_reporters.md):
  the codes for products and countries

No account is needed. A free key makes large requests faster: see
[`ct_set_key()`](https://charlescoverdale.github.io/comtrade/reference/ct_set_key.md).
Replies are saved for a day, and
[`ct_cache_clear()`](https://charlescoverdale.github.io/comtrade/reference/ct_cache_clear.md)
deletes them. If the UN cannot be reached, an older saved copy is used,
with a warning that gives its date.

The data are the UN's copyright. Its
[terms](https://uncomtrade.org/docs/policy-on-comtrade-data-use/) limit
passing them on. This package is not made or endorsed by the United
Nations.

## See also

Useful links:

- <https://charlescoverdale.github.io/comtrade/>

- <https://github.com/charlescoverdale/comtrade>

- Report bugs at <https://github.com/charlescoverdale/comtrade/issues>

## Author

**Maintainer**: Charles Coverdale <charlesfcoverdale@gmail.com>
([ORCID](https://orcid.org/0009-0005-0405-6153))

Authors:

- Charles Coverdale <charlesfcoverdale@gmail.com>
  ([ORCID](https://orcid.org/0009-0005-0405-6153))
