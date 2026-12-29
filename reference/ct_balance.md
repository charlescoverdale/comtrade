# Trade balance

Exports less imports of goods, by partner and year.

## Usage

``` r
ct_balance(
  reporter,
  partner = "0",
  year = NULL,
  commodity = "TOTAL",
  cache = TRUE
)
```

## Arguments

- reporter:

  The country, as an ISO 3-letter code such as `"GBR"`.

- partner:

  The country traded with, or several. `"0"` (the default) is the world,
  and `"all"` is every partner and the world.

- year:

  Years from 1988. `NULL` (the default) is the last year reported.

- commodity:

  One product code. `"TOTAL"` (the default) is all goods.

- cache:

  If `TRUE` (the default), keep the reply and use it again for a day.
  `FALSE` asks the UN again, and never uses a saved copy.

## Value

A data frame with columns `partner`, `partner_desc`, `year`, `exports`,
`imports` and `balance`, in US dollars. The largest balances of each
year, either way, come first.

## Details

Most countries count freight and insurance in the value of imports but
not of exports, so the balance is a little lower than it would be on one
basis. Two countries' balances with each other rarely mirror each other
either: see
[`ct_trade()`](https://charlescoverdale.github.io/comtrade/reference/ct_trade.md).

The UN keeps no row where there was no trade, so a side with no row is
0. If the country did not report its exports or its imports for the year
at all, that side is missing, and so is the balance.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # US goods balance with China
  ct_balance("USA", partner = "CHN", year = 2023)
})
#> ℹ Using UN Comtrade without a key. Large requests are split, which is slower.
#> ℹ A free key from <https://comtradedeveloper.un.org> helps: see `ct_set_key()`.
#> This message is displayed once per session.
#>   partner partner_desc year      exports      imports       balance
#> 1     156        China 2023 147805519996 448017376384 -300211856388
options(op)
# }
```
