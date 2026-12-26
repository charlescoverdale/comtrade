# Build R/sysdata.rda from the UN's own lists: country codes, product names, and
# the table that links the Harmonised System to SITC and BEC. Run from the package
# root before each release:
#
#   Rscript data-raw/reference.R [folder with the files already downloaded]

api <- "https://comtradeapi.un.org/files/v1/app/reference/"
files <- c(
  Reporters.json = paste0(api, "Reporters.json"),
  partnerAreas.json = paste0(api, "partnerAreas.json"),
  HS.json = paste0(api, "HS.json"), S4.json = paste0(api, "S4.json"),
  SS.json = paste0(api, "SS.json"),
  B4.json = paste0(api, "B4.json"), EB.json = paste0(api, "EB.json"),
  corr.xlsx = "https://unstats.un.org/unsd/classifications/Econ/tables/HS-SITC-BEC%20Correlations_2022.xlsx"
)
folder <- commandArgs(TRUE)
if (length(folder) == 0L) {
  folder <- tempfile("un_")
  dir.create(folder)
  for (f in names(files)) utils::download.file(files[[f]], file.path(folder, f), mode = "wb", quiet = TRUE)
}
read_un <- function(f) {
  txt <- readLines(file.path(folder, f), encoding = "UTF-8", warn = FALSE)
  jsonlite::fromJSON(sub("^\ufeff", "", paste(txt, collapse = "\n")))$results
}
tidy <- function(x) trimws(gsub("\\s+", " ", x))

# --- Countries. The UN's codes are not always ISO numbers: the United States is
# 842, France 251, India 699, Switzerland 757 and Norway 579. A country that has
# split or merged has a code for each period.
year <- function(x) suppressWarnings(as.integer(substr(x, 1, 4)))
r <- read_un("Reporters.json")
p <- read_un("partnerAreas.json")
rep <- data.frame(code = r$reporterCode, iso3 = tidy(r$reporterCodeIsoAlpha3), name = tidy(r$reporterDesc),
                  from = year(r$entryEffectiveDate), to = year(r$entryExpiredDate), is_group = r$isGroup, reporter = TRUE)
par <- data.frame(code = p$PartnerCode, iso3 = tidy(p$PartnerCodeIsoAlpha3), name = tidy(p$PartnerDesc),
                  from = year(p$entryEffectiveDate), to = year(p$entryExpiredDate), is_group = p$isGroup, reporter = FALSE)
countries <- rbind(rep, par[!par$code %in% rep$code, ])
countries$from[countries$from <= 1900L] <- NA
countries <- countries[order(countries$name), ]
rownames(countries) <- NULL
stopifnot(!anyDuplicated(countries$code), nrow(rep) > 200L,
          identical(countries$name[countries$code == 0], "World"))

# --- Product names. The text starts with the code.
products <- function(f) {
  x <- read_un(f)
  text <- tidy(x$text)
  strip <- startsWith(text, paste0(x$id, " - "))
  text[strip] <- substring(text[strip], nchar(x$id[strip]) + 4L)
  text <- gsub(" ?:-+ ?", ": ", sub("^(- ?)+", "", text))
  data.frame(code = x$id, description = tidy(text),
             parent = ifelse(x$parent %in% c("#", "TOTAL", "-1"), NA, x$parent))
}
hs <- products("HS.json")
hs <- hs[grepl("^[0-9]{2,6}$", hs$code), ]
hs$level <- nchar(hs$code)
# SITC in every edition, described as in Revision 4 where the code is in it. The
# codes with an X are what a country did not assign further.
sitc <- products("SS.json")[c("code", "description")]
s4 <- products("S4.json")
i <- match(sitc$code, s4$code)
sitc$description[!is.na(i)] <- s4$description[i[!is.na(i)]]
stopifnot(all(s4$code %in% sitc$code))
bec <- products("B4.json")[c("code", "description")]
ebops <- products("EB.json")

# --- Links between classifications: SITC Rev. 4 and BEC Rev. 4 for each six-digit
# product. HS 2022 first, then codes that only earlier editions had.
x <- as.data.frame(readxl::read_excel(file.path(folder, "corr.xlsx"), col_types = "text", na = c("", "NULL")))
links <- NULL
for (edition in c("HS22", "HS17", "HS12", "HS07", "HS02", "HS96", "HS92")) {
  new <- unique(stats::setNames(x[c(edition, "SITC4", "BEC4")], c("hs", "sitc", "bec")))
  new <- new[grepl("^[0-9]{6}$", new$hs) & !new$hs %in% links$hs & !is.na(new$sitc) & !is.na(new$bec), ]
  if (nrow(new)) links <- rbind(links, cbind(new, edition = sub("^HS", "", edition)))
}
rownames(links) <- NULL
stopifnot(sum(links$edition == "22") > 5000L, !anyNA(links), all(links$sitc %in% sitc$code),
          all(links$bec %in% bec$code), all(links$hs %in% hs$code))

save(countries, hs, sitc, bec, ebops, links, file = "R/sysdata.rda", version = 2, compress = "xz")
