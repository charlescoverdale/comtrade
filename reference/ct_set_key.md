# Set your UN Comtrade key

A key is optional. Without one the UN sends at most 500 rows for one
year at a time, and this package splits larger requests. With a free key
from <https://comtradedeveloper.un.org> the limits are 100,000 rows and
12 years, and the UN allows 500 requests a day.

## Usage

``` r
ct_set_key(key, install = FALSE)
```

## Arguments

- key:

  Your key, as text.

- install:

  If `TRUE`, also set the environment variable `COMTRADE_API_KEY`, for
  programs that you start from this session. It is not saved.

## Value

The key, invisibly.

## Details

The key lasts until you close R. To keep it, add the line
`COMTRADE_API_KEY=your-key` to your `.Renviron` file
(`file.edit("~/.Renviron")` opens it) and restart R.

## Examples

``` r
op <- options(comtrade.key = NULL)
ct_set_key("your-key")
#> Comtrade key set for this session.
#> ℹ To keep it, add the line `COMTRADE_API_KEY=your-key` to ~/.Renviron.
options(op)
```
