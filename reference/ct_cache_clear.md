# Delete saved replies

Deletes the replies from UN Comtrade that this package has saved.

## Usage

``` r
ct_cache_clear()
```

## Value

`TRUE` if there was something to delete and `FALSE` if not, invisibly.

## Details

They are in `tools::R_user_dir("comtrade", "cache")`, or in the folder
set with `options(comtrade.cache_dir = "path")`. Only files that this
package saved are deleted. Anything else in the folder is left alone.

## Examples

``` r
op <- options(comtrade.cache_dir = file.path(tempdir(), "comtrade"))
ct_cache_clear()
#> There are no saved replies.
options(op)
```
