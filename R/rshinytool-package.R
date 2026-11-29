#' @keywords internal
"_PACKAGE"

#' @import shiny
#' @importFrom S7 new_class new_object new_generic method method<-
#'   class_character
NULL

.onLoad <- function(libname, pkgname) {
  S7::methods_register()
}
