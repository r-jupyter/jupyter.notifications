# Returns the emoji of a notification: NULL, an emoji, or the emoji named by
# its Unicode name (R/sysdata.rda, from data-raw/emoji.R).
check_emoji <- function(emoji, call = rlang::caller_env()) {
  if (is.null(emoji)) {
    return(NULL)
  }
  if (!rlang::is_string(emoji)) {
    cli::cli_abort(
      "{.arg emoji} must be a single string, not {.obj_type_friendly {emoji}}.",
      call = call
    )
  }
  emoji <- enc2utf8(as.character(emoji))
  if (emoji %in% emoji_names) {
    return(emoji)
  }

  name <- tolower(gsub("_", " ", emoji, fixed = TRUE))
  if (name %in% names(emoji_names)) {
    return(unname(emoji_names[[name]]))
  }

  close <- utils::head(agrep(name, names(emoji_names), value = TRUE), 3)
  cli::cli_abort(
    c(
      "{.arg emoji} must be an emoji, or the name of one, not {.val {emoji}}.",
      i = if (length(close)) "Did you mean {.or {.val {close}}}?"
    ),
    call = call
  )
}
