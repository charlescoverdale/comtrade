# Clear the Comtrade Cache

Remove all cached Comtrade API responses from the local cache directory.

## Usage

``` r
ct_cache_clear()
```

## Value

Invisibly returns `TRUE` if the cache was cleared, `FALSE` if no cache
directory existed.

## Details

In a folder set with `options(comtrade.cache_dir = )`, only files that
comtrade downloaded are deleted. Anything else there is left alone.

## Examples

``` r
# \donttest{
op <- options(comtrade.cache_dir = file.path(tempdir(), "comtrade"))
ct_cache_clear()
#> No cache directory found.
options(op)
# }
```
