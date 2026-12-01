# CRAN submission comments: comtrade 0.1.2

## Reason for this submission

Bug-fix release. Requests to the UN Comtrade API now time out instead of
hanging the R session when the server accepts a connection and then
stops sending. Details in NEWS.md.

## R CMD check results

0 errors | 0 warnings | 0 notes (`R CMD check --as-cran --run-donttest`
with the remote incoming checks, R 4.5.2, macOS), apart from one NOTE
from local tooling: HTML Tidy on this machine is too old to validate the
HTML manual.

Network-dependent examples sit in `\donttest{}`, wrap their calls in
`tryCatch()` and guard on the result, so a rate-limited or unavailable
API cannot fail the check. Network-dependent tests are skipped on CRAN.

## Downstream dependencies

None on CRAN.
