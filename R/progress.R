#' Show the progress of a computation
#'
#' @description
#' `notify_progress()` shows a notification of type `"in-progress"`, and
#' returns a handle to update it while the computation goes:
#'
#' * `$update(message = NULL, type = NULL, progress = NULL, emoji = NULL)`
#'   changes the notification: its message, its type (for example
#'   `"success"` when the computation is done, see [notify()]), its progress
#'   or its emoji. Arguments left `NULL` are unchanged. Returns the handle, invisibly.
#' * `$dismiss()` removes the notification.
#' * `$release()` leaves the notification as it is, and lets go of it: the
#'   frontend keeps showing it, as it does one of [notify()], and R can't
#'   change it any more.
#' * `$id` is the notification's id.
#'
#' Updates show while the cell is still running. The handle holds a comm to
#' the frontend until `$dismiss()` or `$release()`: without either, the
#' notification keeps its comm for the session.
#'
#' A frontend that doesn't show notifications closes the comm. `$update()`
#' and `$dismiss()` then do nothing: they never stop the computation.
#'
#' Without comms, as outside a kernel, the notification and the updates that
#' change its message, type or emoji are signalled as messages of class
#' `jupyter_notification` (see [notify()]); progress alone is not.
#'
#' @inheritParams notify
#' @param progress The progress, between 0 and 1, or `NULL` when it is
#'   unknown.
#'
#' @returns A handle to the notification, an object of class
#'   `jupyter_notification_handle`.
#'
#' @examples
#' n <- notify_progress("Fitting models")
#' for (i in 1:4) {
#'   Sys.sleep(0.1)
#'   n$update(progress = i / 4)
#' }
#' n$update("Models fitted", type = "success")
#' n$release()
#'
#' @export
notify_progress <- function(message, progress = NULL, emoji = NULL) {
  message <- check_message(message)
  check_progress(progress)
  emoji <- check_emoji(emoji)
  NotificationHandle$new(list(
    message = message,
    type = "in-progress",
    progress = progress,
    emoji = emoji
  ))
}

NotificationHandle <- R6::R6Class(
  "jupyter_notification_handle",
  public = list(
    initialize = function(fields) {
      fields <- compact(fields)
      private$.id <- notification_id()
      private$fallback <- fields
      private$comm <- notification_open(private$.id, fields)
    },

    update = function(
      message = NULL,
      type = NULL,
      progress = NULL,
      emoji = NULL
    ) {
      private$check_active()
      if (!is.null(message)) {
        message <- check_message(message)
      }
      if (!is.null(type)) {
        type <- check_type(type, c(notification_types, "in-progress"))
      }
      check_progress(progress)
      emoji <- check_emoji(emoji)

      fields <- compact(list(
        message = message,
        type = type,
        progress = progress,
        emoji = emoji
      ))
      if (is.null(private$comm)) {
        if (!is.null(message) || !is.null(type) || !is.null(emoji)) {
          private$fallback <- utils::modifyList(private$fallback, fields)
          notification_fallback(private$fallback)
        }
      } else if (length(fields)) {
        comm_try(
          private$comm$send(data = c(list(method = "update"), fields))
        )
      }
      invisible(self)
    },

    dismiss = function() {
      private$check_active()
      private$state <- "dismissed"
      if (!is.null(private$comm)) {
        notification_dismiss(private$comm)
        private$comm <- NULL
      }
      invisible(self)
    },

    release = function() {
      private$check_active()
      private$state <- "released"
      if (!is.null(private$comm)) {
        comm_try(private$comm$close())
        private$comm <- NULL
      }
      invisible(self)
    },

    print = function(...) {
      cat(sprintf(
        "<jupyter_notification_handle %s, %s>\n",
        private$.id,
        private$state
      ))
      invisible(self)
    }
  ),

  active = list(
    id = function() private$.id
  ),

  private = list(
    .id = NULL,
    comm = NULL,
    state = "shown",
    fallback = NULL,

    check_active = function(call = rlang::caller_env()) {
      if (private$state != "shown") {
        cli::cli_abort(
          "Notification {.val {private$.id}} was {private$state}.",
          call = call
        )
      }
    }
  )
)

compact <- function(x) {
  x[!vapply(x, is.null, logical(1))]
}

check_progress <- function(progress, call = rlang::caller_env()) {
  if (is.null(progress)) {
    return(invisible())
  }
  if (
    !is.numeric(progress) ||
      length(progress) != 1 ||
      is.na(progress) ||
      progress < 0 ||
      progress > 1
  ) {
    cli::cli_abort(
      "{.arg progress} must be a number between 0 and 1, or {.code NULL}.",
      call = call
    )
  }
}
