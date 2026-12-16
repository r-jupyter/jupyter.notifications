# Returns the emoji of a notification, NULL or a short string: an emoji, or
# a short sequence of them, as frontends accept (PROTOCOL.md).
check_emoji <- function(emoji, call = rlang::caller_env()) {
  if (is.null(emoji)) {
    return(NULL)
  }
  if (!rlang::is_string(emoji) || !nzchar(emoji) || nchar(emoji) > 8) {
    cli::cli_abort(
      "{.arg emoji} must be an emoji, such as {.val \U1F389}, or {.code NULL}.",
      call = call
    )
  }
  enc2utf8(as.character(emoji))
}
