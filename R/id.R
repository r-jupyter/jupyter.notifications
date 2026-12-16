# Notification ids, PROTOCOL.md: unique in the R process, including across
# kernel restarts, which start a new process. R generates them so that it
# never waits for the frontend.
#
# The token is made by tempfile(), which doesn't use R's random number
# generator: notifying never changes .Random.seed.

the <- new.env(parent = emptyenv())
the$count <- 0L

notification_id <- function() {
  if (is.null(the$token)) {
    the$token <- basename(tempfile(""))
  }
  the$count <- the$count + 1L
  paste0(the$token, "-", the$count)
}
