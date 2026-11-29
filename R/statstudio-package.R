#' @keywords internal
"_PACKAGE"

#' @import shiny
#' @importFrom S7 new_class new_object new_generic method method<- S7_object
#'   class_character class_function class_list class_logical class_any
NULL

.onLoad <- function(libname, pkgname) {
  S7::methods_register()
}
