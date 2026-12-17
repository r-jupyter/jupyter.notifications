answered_comm <- function(kernel) {
  comms <- kernel$comms("r-jupyter.notifications")
  comms[[length(comms)]]
}

methods <- function(kernel, comm) {
  vapply(kernel$sent(comm), function(message) message$type, character(1))
}

test_that("actions are sent as buttons, and keep the comm open", {
  kernel <- hera::local_mock_kernel()

  notify_warning(
    "Which filter()?",
    actions = list(
      "Prefer dplyr" = function() NULL,
      "Prefer stats" = function() NULL
    )
  )

  comm <- answered_comm(kernel)
  expect_equal(methods(kernel, comm), "open")
  expect_equal(
    kernel$sent(comm)[[1]]$data$actions,
    list(
      list(id = "1", label = "Prefer dplyr"),
      list(id = "2", label = "Prefer stats")
    )
  )
})

answer <- function(kernel, ...) {
  kernel$frontend_open(
    "r-jupyter.notifications.answer",
    data = list(version = 1L, ...)
  )
}

test_that("a click runs its action once, and dismisses everywhere", {
  kernel <- hera::local_mock_kernel()
  clicked <- character()

  id <- notify(
    "Which?",
    actions = list(
      a = function() clicked <<- c(clicked, "a"),
      b = function() clicked <<- c(clicked, "b")
    )
  )
  comm <- answered_comm(kernel)
  answer(kernel, method = "action", notification = id, action = "2")
  answer(kernel, method = "action", notification = id, action = "1")

  expect_equal(clicked, "b")
  sent <- kernel$sent(comm)
  expect_equal(methods(kernel, comm), c("open", "send", "close"))
  expect_equal(sent[[2]]$data, list(method = "dismiss"))
})

test_that("R closes the comm of each answer", {
  kernel <- hera::local_mock_kernel()

  id <- notify("Which?", actions = list(a = function() NULL))
  answers <- list(
    answer(kernel, method = "action", notification = id, action = "1"),
    answer(kernel, method = "dismissed", notification = id)
  )

  for (comm in answers) {
    expect_equal(methods(kernel, comm), "close")
  }
})

test_that("an answer runs the action after a frontend closed the comm", {
  # A frontend without the extension closes the notification's comm at
  # once: the answer comes on a comm of the answering frontend's own.
  kernel <- hera::local_mock_kernel()
  clicked <- FALSE

  id <- notify("Which?", actions = list(a = function() clicked <<- TRUE))
  kernel$frontend_close(answered_comm(kernel))
  answer(kernel, method = "action", notification = id, action = "1")

  expect_true(clicked)
})

test_that("a dismissal runs nothing, and closes the comm", {
  kernel <- hera::local_mock_kernel()
  clicked <- FALSE

  id <- notify("Which?", actions = list(a = function() clicked <<- TRUE))
  comm <- answered_comm(kernel)
  answer(kernel, method = "dismissed", notification = id)
  answer(kernel, method = "action", notification = id, action = "1")

  expect_false(clicked)
  expect_equal(methods(kernel, comm), c("open", "send", "close"))
})

test_that("unknown answers are ignored", {
  kernel <- hera::local_mock_kernel()
  clicked <- FALSE

  id <- notify("Which?", actions = list(a = function() clicked <<- TRUE))
  comm <- answered_comm(kernel)
  for (data in list(
    list(version = 1L, method = "action", notification = id, action = "3"),
    list(version = 1L, method = "action", notification = id, action = 1L),
    list(version = 1L, method = "action", notification = id),
    list(version = 1L, method = "action", notification = "x-1", action = "1"),
    list(version = 2L, method = "action", notification = id, action = "1"),
    list(method = "action", notification = id, action = "1"),
    list(version = 1L, method = "run", notification = id, code = "q()"),
    # `$` would read these as `method`, `notification` and `action`.
    list(
      version = 1L,
      methodName = "action",
      notification = id,
      action = "1"
    ),
    list(
      version = 1L,
      method = "action",
      notificationId = id,
      action = "1"
    ),
    list(
      version = 1L,
      method = "action",
      notification = id,
      actionId = "1"
    ),
    list()
  )) {
    kernel$frontend_open("r-jupyter.notifications.answer", data = data)
  }

  expect_false(clicked)
  expect_equal(methods(kernel, comm), "open")
})

test_that("an error in an action is shown as a notification", {
  kernel <- hera::local_mock_kernel()

  id <- notify("Which?", actions = list(a = function() stop("Nope.")))
  answer(kernel, method = "action", notification = id, action = "1")

  error <- kernel$sent(answered_comm(kernel))[[1]]$data
  expect_equal(error$type, "error")
  expect_equal(error$message, "Nope.")
})

test_that("without actions, the comm closes at once", {
  kernel <- hera::local_mock_kernel()

  notify("Hi", actions = list())

  comm <- answered_comm(kernel)
  expect_equal(methods(kernel, comm), c("open", "close"))
  expect_null(kernel$sent(comm)[[1]]$data$actions)
})

test_that("actions are checked", {
  expect_snapshot(error = TRUE, {
    notify("x", actions = function() NULL)
    notify("x", actions = list(function() NULL))
    notify("x", actions = list(a = function() NULL, function() NULL))
    notify("x", actions = list(a = "q()"))
    notify("x", actions = list(a = function() NULL, a = function() NULL))
  })
})

test_that("without comms, a notification with actions is a message", {
  hera::local_mock_kernel(capabilities = character())

  expect_message(
    notify("Which?", actions = list(a = function() NULL)),
    "Which?",
    class = "jupyter_notification"
  )
})

test_that("outside a kernel, a notification with actions is a message", {
  skip_if(hera::is_xeusr())

  expect_message(
    notify("Which?", actions = list(a = function() NULL)),
    "Which?",
    class = "jupyter_notification"
  )
})
