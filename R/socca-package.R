#' @keywords internal
#' @importFrom data.table := .BY .EACHI .GRP .I .N .NGRP .SD
"_PACKAGE"

# Bare column names used in data.table [i, j]/:= NSE - collected here in
# one place after devtools::check(), rather than fixed at each call site.
utils::globalVariables(c("u", "year", "i_u"))
