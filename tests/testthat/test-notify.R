test_that("notify() opens a comm with the notification, then closes it", {
  kernel <- hera::local_mock_kernel()

  id <- notify("Hello, JupyterLab!")

  comms <- kernel$comms("r-jupyter.notifications")
  expect_length(comms, 1)

  sent <- kernel$sent(comms[[1]])
  expect_equal(
    vapply(sent, function(message) message$type, character(1)),
    c("open", "close")
  )
  expect_equal(
    sent[[1]]$data,
    list(
      version = 1L,
      id = id,
      message = "Hello, JupyterLab!",
      type = "default"
    )
  )
})

test_that("notify() publishes no output", {
  kernel <- hera::local_mock_kernel()

  expect_invisible(notify("Quiet"))
  expect_length(kernel$outputs(), 0)
})

test_that("each notification has its own comm and id", {
  kernel <- hera::local_mock_kernel()

  ids <- c(notify("one"), notify("two"))

  expect_length(unique(ids), 2)
  comms <- kernel$comms("r-jupyter.notifications")
  expect_length(comms, 2)
  sent_ids <- vapply(
    comms,
    function(comm) kernel$sent(comm)[[1]]$data$id,
    character(1)
  )
  expect_setequal(sent_ids, ids)
})

test_that("ids share a token and count up", {
  ids <- c(notification_id(), notification_id())

  parts <- strsplit(ids, "-", fixed = TRUE)
  expect_equal(parts[[1]][[1]], parts[[2]][[1]])
  expect_equal(
    as.integer(parts[[2]][[2]]),
    as.integer(parts[[1]][[2]]) + 1L
  )
})

test_that("notifying doesn't use R's random number generator", {
  set.seed(1)
  seed <- .Random.seed

  notification_id()
  notify("Seed untouched") |> suppressMessages()

  expect_identical(.Random.seed, seed)
})

test_that("without comms, notify() signals a message", {
  hera::local_mock_kernel(capabilities = character())

  expect_message(
    id <- notify("Hello, console!"),
    "Hello, console!",
    class = "jupyter_notification"
  )
  expect_type(id, "character")
})

test_that("outside a kernel, notify() signals a message", {
  skip_if(hera::is_xeusr())

  expect_message(notify("Hello"), "Hello", class = "jupyter_notification")
})

test_that("the message must be a single string", {
  expect_snapshot(error = TRUE, {
    notify(1)
    notify(c("a", "b"))
    notify(NA_character_)
  })
})

test_that("the message is sent as a plain string", {
  kernel <- hera::local_mock_kernel()

  notify(I("As is"))

  comm <- kernel$comms("r-jupyter.notifications")[[1]]
  expect_identical(kernel$sent(comm)[[1]]$data$message, "As is")
})
