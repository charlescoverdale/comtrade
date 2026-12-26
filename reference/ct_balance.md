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

  ISO 3-letter code of the reporting country, such as `"GBR"`.

- partner:

  The country traded with, or several. `"0"` (the default) is the world,
  and `"all"` every partner.

- year:

  One year or more. `NULL` (the default) is the last year reported.

- commodity:

  One product code. `"TOTAL"` (the default) is all goods.

- cache:

  If `TRUE` (the default), keep the reply for 24 hours.

## Value

A data frame with columns `partner`, `partner_desc`, `year`, `exports`,
`imports` and `balance`, in US dollars.

## Details

Exports are valued free on board and imports with insurance and freight,
as countries report them, so a balance is a little lower than one on a
common basis.

For total trade, `exports` or `imports` is missing if the country did
not report it. For a product or a single partner it is zero, since the
UN keeps no row where there was no trade.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = tempdir())
try({
  # US goods balance with China
  ct_balance("USA", partner = "CHN", year = 2023)
})
#> ℹ Using UN Comtrade without a key. Each request is limited to 500 rows, so
#>   large ones are split and slower.
#> ℹ Get a free key at <https://comtradedeveloper.un.org/> and pass it to
#>   `ct_set_key()`.
#> This message is displayed once per session.
#> Waiting 3s for throttling delay ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#>   partner partner_desc year      exports      imports       balance
#> 1     156        China 2023 147805519996 448017376384 -300211856388
options(op)
# }
```
