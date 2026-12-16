# Builds the table of emoji names in R/sysdata.rda, from Unicode's
# emoji-test.txt (https://unicode.org/Public/emoji/latest/emoji-test.txt),
# Copyright Unicode, Inc., under the Unicode License v3
# (https://www.unicode.org/license.txt).
#
# Rscript data-raw/emoji.R path/to/emoji-test.txt

path <- commandArgs(trailingOnly = TRUE)[[1]]
lines <- readLines(path, encoding = "UTF-8")
lines <- grep("; fully-qualified +#", lines, value = TRUE)

# "1F99A ; fully-qualified # 🦚 E11.0 peacock"
comment <- sub("^[^#]*# ", "", lines)
emoji <- sub(" .*$", "", comment)
name <- sub("^\\S+ E[0-9.]+ ", "", comment)

stopifnot(!anyDuplicated(name), all(nzchar(emoji)), all(nzchar(name)))
emoji_names <- stats::setNames(enc2utf8(emoji), tolower(name))

usethis::use_data(emoji_names, internal = TRUE, overwrite = TRUE)
