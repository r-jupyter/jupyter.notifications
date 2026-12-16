#' Show a notification
#'
#' @description
#' `notify()` asks the Jupyter frontend to show a notification, outside the
#' cell's output. In JupyterLab, the
#' [jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications)
#' extension shows it with JupyterLab's own notifications.
#'
#' R doesn't wait for the frontend: `notify()` returns at once, and the
#' notification shows while the cell is still running.
#'
#' @details
#' In a xeus-r kernel, `notify()` opens a comm to the frontend, as
#' described in the package's
#' [protocol](https://github.com/r-jupyter/jupyter.notifications/blob/main/PROTOCOL.md),
#' which documents each of its versions. A frontend without
#' the extension doesn't show it, and R can't tell.
#'
#' Elsewhere, as in a terminal or a kernel without comms, `notify()` signals
#' the notification as a message of class `jupyter_notification`, so that it
#' isn't lost.
#'
#' @param message The text of the notification, a single string. Plain
#'   text: Markdown and HTML are shown as they are. Frontends may shorten
#'   long messages.
#'
#' @returns The id of the notification, invisibly.
#'
#' @examples
#' notify("Hello, JupyterLab!")
#'
#' @export
notify <- function(message) {
  message <- check_message(message)
  notification_create(list(message = message, type = "default"))
}

# The comm target and the version of the protocol, PROTOCOL.md.
notification_target <- "r-jupyter.notifications"
notification_protocol_version <- 1L

# Creates a notification from its fields, and returns its id, invisibly.
notification_create <- function(fields) {
  id <- notification_id()

  if (!hera::xeusr_has_capability("comm")) {
    notification_fallback(fields)
    return(invisible(id))
  }

  comm <- hera::comm_new(notification_target, description = "notification")
  if (is.null(comm)) {
    notification_fallback(fields)
    return(invisible(id))
  }

  comm$open(
    data = c(list(version = notification_protocol_version, id = id), fields)
  )
  comm$close()

  invisible(id)
}

# Where there are no comms, the notification is a message, which callers can
# catch by its class.
notification_fallback <- function(fields) {
  rlang::inform(
    fields$message,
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
