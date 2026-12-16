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

test_that("a click runs its action once, and dismisses everywhere", {
  kernel <- hera::local_mock_kernel()
  clicked <- character()

  notify(
    "Which?",
    actions = list(
      a = function() clicked <<- c(clicked, "a"),
      b = function() clicked <<- c(clicked, "b")
    )
  )
  comm <- answered_comm(kernel)
  kernel$frontend_send(comm, list(method = "action", id = "2"))
  kernel$frontend_send(comm, list(method = "action", id = "1"))

  expect_equal(clicked, "b")
  sent <- kernel$sent(comm)
  expect_equal(methods(kernel, comm), c("open", "send", "close"))
  expect_equal(sent[[2]]$data, list(method = "dismiss"))
})

test_that("a dismissal runs nothing, and closes the comm", {
  kernel <- hera::local_mock_kernel()
  clicked <- FALSE

  notify("Which?", actions = list(a = function() clicked <<- TRUE))
  comm <- answered_comm(kernel)
  kernel$frontend_send(comm, list(method = "dismissed"))
  kernel$frontend_send(comm, list(method = "action", id = "1"))

  expect_false(clicked)
  expect_equal(methods(kernel, comm), c("open", "send", "close"))
})

test_that("unknown answers are ignored", {
  kernel <- hera::local_mock_kernel()
  clicked <- FALSE

  notify("Which?", actions = list(a = function() clicked <<- TRUE))
  comm <- answered_comm(kernel)
  for (data in list(
    list(method = "action", id = "3"),
    list(method = "action", id = 1L),
    list(method = "action"),
    list(method = "run", code = "q()"),
    list()
  )) {
    kernel$frontend_send(comm, data)
  }

  expect_false(clicked)
  expect_equal(methods(kernel, comm), "open")
})

test_that("an error in an action is shown as a notification", {
  kernel <- hera::local_mock_kernel()

  notify("Which?", actions = list(a = function() stop("Nope.")))
  kernel$frontend_send(answered_comm(kernel), list(method = "action", id = "1"))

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
