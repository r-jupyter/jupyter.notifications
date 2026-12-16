#' Show a notification
#'
#' @description
#' `notify()` asks the Jupyter frontend to show a notification, outside the
#' cell's output. In JupyterLab, the
#' [jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications)
#' extension shows it with JupyterLab's own notifications.
#'
#' `notify_info()`, `notify_success()`, `notify_warning()` and
#' `notify_error()` show a notification of that type.
#'
#' R doesn't wait for the frontend: `notify()` returns at once, and the
#' notification shows while the cell is still running.
#'
#' @details
#' In a xeus-r kernel, `notify()` opens a comm to the frontend, as
#' described in the package's
#' [protocol](https://github.com/r-jupyter/jupyter.notifications/blob/main/PROTOCOL.md),
#' which documents each of its versions.
#'
#' Frontends with the
#' [jupyterlab-frontend-capabilities](https://github.com/r-jupyter/jupyterlab-frontend-capabilities)
#' plugin tell the kernel what they support. When the frontends connected to
#' the kernel say so, but none says it shows notifications, `notify()` does as
#' without comms, below. Without a frontend that says what it supports, R
#' can't tell, and sends the notification.
#'
#' Elsewhere, as in a terminal or a kernel without comms, `notify()` signals
#' the notification as a message of class `jupyter_notification`, so that it
#' isn't lost. The condition's `notification_type` field is its type, and
#' its message starts with the emoji.
#'
#' The frontend decides how each type looks, and for how long it shows.
#'
#' @param message The text of the notification, a single string. Plain
#'   text: Markdown and HTML are shown as they are. Frontends may shorten
#'   long messages.
#' @param type The type of notification: `"default"`, `"info"`,
#'   `"success"`, `"warning"` or `"error"`.
#' @param emoji An emoji to show with the notification, as `"🎉"`, or
#'   `NULL` for none. Frontends show it before the message.
#'
#' @returns The id of the notification, invisibly.
#'
#' @examples
#' notify("Hello, JupyterLab!")
#' notify("Data imported", type = "success")
#'
#' notify_info("Starting computation")
#' notify_success("Computation complete")
#' notify_warning("Missing observations")
#' notify_error("Computation failed")
#'
#' notify("All tests pass", emoji = "🎉")
#' notify_success("Deployed", emoji = "🚀")
#'
#' @export
notify <- function(message, type = "default", emoji = NULL) {
  message <- check_message(message)
  type <- check_type(type)
  emoji <- check_emoji(emoji)
  notification_create(list(message = message, type = type, emoji = emoji))
}

#' @rdname notify
#' @export
notify_info <- function(message, emoji = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  notification_create(list(message = message, type = "info", emoji = emoji))
}

#' @rdname notify
#' @export
notify_success <- function(message, emoji = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  notification_create(list(message = message, type = "success", emoji = emoji))
}

#' @rdname notify
#' @export
notify_warning <- function(message, emoji = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  notification_create(list(message = message, type = "warning", emoji = emoji))
}

#' @rdname notify
#' @export
notify_error <- function(message, emoji = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  notification_create(list(message = message, type = "error", emoji = emoji))
}

# The types of version 1 of the protocol that notify() takes. "in-progress"
# is notify_progress()'s.
notification_types <- c(
  "default",
  "info",
  "success",
  "warning",
  "error"
)

# The comm target and the version of the protocol, PROTOCOL.md.
notification_target <- "r-jupyter.notifications"
notification_protocol_version <- 1L

# Creates a notification from its fields, and returns its id, invisibly.
notification_create <- function(fields) {
  id <- notification_id()
  comm <- notification_open(id, compact(fields))
  if (!is.null(comm)) {
    comm$close()
  }
  invisible(id)
}

# Opens the comm of a new notification, and returns it. Without comms, or
# without a frontend to show it, the notification is a message, and the comm
# is NULL.
notification_open <- function(id, fields) {
  comm <- if (hera::xeusr_has_capability("comm") && notification_shown()) {
    hera::comm_new(notification_target, description = "notification")
  }
  if (is.null(comm)) {
    notification_fallback(fields)
    return(NULL)
  }

  comm$open(
    data = c(list(version = notification_protocol_version, id = id), fields)
  )
  comm
}

# Whether a frontend may show notifications: one says it does, or none says
# what it supports, as a frontend without jupyterlab-frontend-capabilities.
notification_shown <- function() {
  !hera::frontend_has(capabilities_target) ||
    hera::frontend_has(
      notification_target,
      protocol = notification_protocol_version
    )
}

# The protocol of frontends that say what they support.
capabilities_target <- "r-jupyter.frontend-capabilities"

# Where there are no comms, the notification is a message, which callers can
# catch by its class.
notification_fallback <- function(fields) {
  rlang::inform(
    paste(c(fields$emoji, fields$message), collapse = " "),
    class = "jupyter_notification",
    notification_type = fields$type
  )
}

# Returns the message as a plain string: a class such as AsIs, from I(),
# would make it a JSON array.
check_message <- function(message, call = rlang::caller_env()) {
  if (!rlang::is_string(message)) {
    cli::cli_abort(
      "{.arg message} must be a single string, not {.obj_type_friendly {message}}.",
      call = call
    )
  }
  as.character(message)
}

check_type <- function(
  type,
  values = notification_types,
  call = rlang::caller_env()
) {
  # arg_match() alone accepts the whole vector of choices.
  if (!rlang::is_string(type)) {
    cli::cli_abort(
      "{.arg type} must be a single string, not {.obj_type_friendly {type}}.",
      call = call
    )
  }
  rlang::arg_match(type, values, error_call = call)
}
