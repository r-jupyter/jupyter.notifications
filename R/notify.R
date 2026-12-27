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
#' Frontends with an extension of
#' [r-jupyter](https://github.com/r-jupyter) tell the kernel what they
#' support. When the frontends connected to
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
#' # Actions
#'
#' With `actions`, the notification shows a button for each, and asks the
#' user to choose: clicking one runs its function, in the R session, and
#' dismisses the notification. R holds the functions: the frontend only
#' says which button was clicked.
#'
#' The function runs between cells, after the cell that is running, if any.
#' What it returns is ignored. An error in it is shown as a notification of
#' type `"error"`.
#'
#' A notification with actions stays until the user clicks one or dismisses
#' it. Its functions are kept until then, or for the session with a frontend
#' that doesn't show actions. Without comms, there is nothing to click: the
#' notification is a message, as above, and the functions never run.
#'
#' @param message The text of the notification, a single string. Plain
#'   text: Markdown and HTML are shown as they are. Frontends may shorten
#'   long messages.
#' @param type The type of notification: `"default"`, `"info"`,
#'   `"success"`, `"warning"` or `"error"`.
#' @param emoji An emoji to show with the notification, or `NULL` for none:
#'   the emoji itself, not its name. The emoji package gives it from its name,
#'   as in `emoji::emoji("tada")`. Frontends show it before the message.
#' @param actions `NULL`, or a named list of functions without arguments:
#'   the names are the labels of the buttons, in order, and each function
#'   runs when its button is clicked. See the section *Actions*.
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
#' notify(
#'   "Which data set?",
#'   actions = list(
#'     "Sample" = function() options(analysis.data = "sample"),
#'     "Full" = function() options(analysis.data = "full")
#'   )
#' )
#'
#' @examplesIf rlang::is_installed("emoji")
#' notify("All tests pass", emoji = emoji::emoji("tada"))
#' notify_success("Deployed", emoji = emoji::emoji("rocket"))
#'
#' @export
notify <- function(message, type = "default", emoji = NULL, actions = NULL) {
  message <- check_message(message)
  type <- check_type(type)
  emoji <- check_emoji(emoji)
  actions <- check_actions(actions)
  notification_create(
    list(message = message, type = type, emoji = emoji),
    actions
  )
}

#' @rdname notify
#' @export
notify_info <- function(message, emoji = NULL, actions = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  actions <- check_actions(actions)
  notification_create(
    list(message = message, type = "info", emoji = emoji),
    actions
  )
}

#' @rdname notify
#' @export
notify_success <- function(message, emoji = NULL, actions = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  actions <- check_actions(actions)
  notification_create(
    list(message = message, type = "success", emoji = emoji),
    actions
  )
}

#' @rdname notify
#' @export
notify_warning <- function(message, emoji = NULL, actions = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  actions <- check_actions(actions)
  notification_create(
    list(message = message, type = "warning", emoji = emoji),
    actions
  )
}

#' @rdname notify
#' @export
notify_error <- function(message, emoji = NULL, actions = NULL) {
  message <- check_message(message)
  emoji <- check_emoji(emoji)
  actions <- check_actions(actions)
  notification_create(
    list(message = message, type = "error", emoji = emoji),
    actions
  )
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
# With actions, R keeps the comm, to dismiss the notification once the user
# answers.
notification_create <- function(fields, actions = NULL) {
  id <- notification_id()
  if (length(actions) > 0) {
    fields$actions <- unname(Map(
      function(id, label) list(id = id, label = label),
      as.character(seq_along(actions)),
      names(actions)
    ))
  }
  comm <- notification_open(id, compact(fields))
  if (is.null(comm)) {
    return(invisible(id))
  }
  if (length(actions) == 0) {
    comm$close()
  } else {
    # Registered again for each notification: the kernel replaces it, and
    # a kernel that restarted, or a mock kernel, has none.
    hera::comm_register_target(
      notification_answer_target,
      notification_on_answer
    )
    assign(
      id,
      list(comm = comm, actions = actions),
      envir = notification_pending
    )
  }
  invisible(id)
}

# The notifications with actions that wait for an answer, by id: their comm
# and their actions.
notification_pending <- new.env(parent = emptyenv())

# The comm target to which a frontend answers a notification with actions
# (PROTOCOL.md, "Actions"). The frontend opens a comm of its own: the
# notification's comm is shared by every frontend, and one without the
# extension closes it, after which the kernel drops what is sent on it.
notification_answer_target <- "r-jupyter.notifications.answer"

# Called when a frontend opens a comm to answer. The first answer to a
# notification dismisses it everywhere, closes its comm, and runs the
# action's function. Fields are read exactly: `$` would take `methodName`
# for `method`.
notification_on_answer <- function(comm, message) {
  comm$close()
  data <- message[["content"]][["data"]]
  if (!is.list(data)) {
    return(invisible())
  }
  version <- data[["version"]]
  method <- data[["method"]]
  id <- data[["notification"]]
  if (
    !is.numeric(version) ||
      length(version) != 1 ||
      !isTRUE(version == notification_protocol_version) ||
      !rlang::is_string(method) ||
      !rlang::is_string(id) ||
      !nzchar(id)
  ) {
    return(invisible())
  }
  pending <- get0(id, envir = notification_pending, inherits = FALSE)
  if (is.null(pending)) {
    return(invisible())
  }
  action <- NULL
  if (identical(method, "action")) {
    action_id <- data[["action"]]
    if (!rlang::is_string(action_id)) {
      return(invisible())
    }
    index <- match(action_id, as.character(seq_along(pending$actions)))
    if (is.na(index)) {
      return(invisible())
    }
    action <- pending$actions[[index]]
  } else if (!identical(method, "dismissed")) {
    return(invisible())
  }
  rm(list = id, envir = notification_pending)
  notification_dismiss(pending$comm)
  if (!is.null(action)) {
    notification_run(action)
  }
  invisible()
}

# Dismisses a notification in every frontend that shows it, and closes its
# comm. A frontend without the extension may have closed the comm already,
# for all of them: the other frontends then keep showing the notification,
# and R ignores their answers.
notification_dismiss <- function(comm) {
  comm_try({
    comm$send(data = list(method = "dismiss"))
    comm$close()
  })
}

# Uses a comm that a frontend may have closed: R ignores it (PROTOCOL.md,
# "Transport").
comm_try <- function(expr) {
  tryCatch(expr, xeusr_comm_closed = function(error) NULL)
  invisible()
}

# Runs an action's function. It runs between cells, where an error has no
# cell to show in: it shows as a notification.
notification_run <- function(action) {
  tryCatch(
    action(),
    error = function(error) {
      notify_error(cli::ansi_strip(conditionMessage(error)))
    }
  )
  invisible()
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
# what it supports, as a frontend without any of r-jupyter's extensions.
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

# Returns the actions as a named list of functions, or NULL for none.
check_actions <- function(actions, call = rlang::caller_env()) {
  if (is.null(actions) || length(actions) == 0 && is.list(actions)) {
    return(NULL)
  }
  labels <- names(actions)
  if (
    !is.list(actions) ||
      is.object(actions) ||
      !all(vapply(actions, is.function, logical(1)))
  ) {
    cli::cli_abort(
      "{.arg actions} must be a named list of functions, not {.obj_type_friendly {actions}}.",
      call = call
    )
  }
  if (is.null(labels) || anyNA(labels) || any(labels == "")) {
    cli::cli_abort(
      "Each of {.arg actions} must have a name: the label of its button.",
      call = call
    )
  }
  if (anyDuplicated(labels)) {
    cli::cli_abort(
      "The names of {.arg actions} must be unique: {.val {labels[duplicated(labels)]}} is repeated.",
      call = call
    )
  }
  actions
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
