#' Check that required suggested packages are installed
#'
#' Verify that a set of suggested packages is available. If any are missing,
#' throws an informative error naming them, with an `install.packages()`
#' call the user can copy-paste.
#'
#' @param pkgs Character vector of package names to check.
#' @param context Character scalar describing the feature that needs them,
#'   used in the error message.
#' @return Invisibly `TRUE` if all packages are available; otherwise an
#'   error.
#' @keywords internal
.check_suggests <- function(pkgs, context = "this feature") {
  v_missing <- pkgs[
    !vapply(pkgs, requireNamespace, quietly = TRUE, FUN.VALUE = logical(1))
  ]

  if (length(v_missing)) {
    stop(
      "To use ",
      context,
      ", please install: ",
      paste(sprintf("'%s'", v_missing), collapse = ", "),
      "\nYou can install them with install.packages(c(",
      paste(sprintf('"%s"', v_missing), collapse = ", "),
      ")).",
      call. = FALSE
    )
  }

  invisible(TRUE)
}
