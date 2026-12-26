## Reason for this submission

Corrects wrong and missing results. The United States, France, India, Switzerland
and Norway returned no data, and several functions could never work. Details in
NEWS.md.

## R CMD check results

0 errors | 0 warnings | 0 notes

Examples that need the UN's service are in `\donttest{}` and wrapped in `try()`,
so a busy service cannot fail the check. Tests that need it are skipped on CRAN.
Examples write only to `tempdir()`.

## Reverse dependencies

None on CRAN.
