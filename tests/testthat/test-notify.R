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

test_that("notify() sends its type", {
  kernel <- hera::local_mock_kernel()

  notify("Data imported", type = "success")

  comm <- kernel$comms("r-jupyter.notifications")[[1]]
  expect_equal(kernel$sent(comm)[[1]]$data$type, "success")
})

test_that("notify_*() send their type", {
  kernel <- hera::local_mock_kernel()

  notify_info("i")
  notify_success("s")
  notify_warning("w")
  notify_error("e")

  sent <- lapply(
    kernel$comms("r-jupyter.notifications"),
    function(comm) kernel$sent(comm)[[1]]$data
  )
  types <- vapply(sent, function(data) data$type, character(1))
  names(types) <- vapply(sent, function(data) data$message, character(1))
  expect_equal(
    types[c("i", "s", "w", "e")],
    c(i = "info", s = "success", w = "warning", e = "error")
  )
})

test_that("the fallback message carries the type", {
  hera::local_mock_kernel(capabilities = character())

  condition <- rlang::catch_cnd(notify_warning("Careful"), "message")
  expect_s3_class(condition, "jupyter_notification")
  expect_equal(condition$notification_type, "warning")
})

test_that("the type must be one of the protocol's", {
  expect_snapshot(error = TRUE, {
    notify("m", type = "fireworks")
    notify("m", type = c("default", "info", "success", "warning", "error"))
  })
})

test_that("notify() sends an emoji", {
  kernel <- hera::local_mock_kernel()

  notify("All tests pass", emoji = "\U1F99A")
  notify_success("Up", emoji = "\U1F44D")
  notify("Party", emoji = "\U1F389")
  notify("Plain")

  sent <- lapply(
    kernel$comms("r-jupyter.notifications"),
    function(comm) kernel$sent(comm)[[1]]$data
  )
  emoji <- vapply(sent, function(data) data$emoji %||% "", character(1))
  names(emoji) <- vapply(sent, function(data) data$message, character(1))
  expect_equal(
    emoji[c("All tests pass", "Up", "Party", "Plain")],
    c(
      "All tests pass" = "\U1F99A",
      Up = "\U1F44D",
      Party = "\U1F389",
      Plain = ""
    )
  )
})

test_that("the emoji must be a short string", {
  expect_snapshot(error = TRUE, {
    notify("m", emoji = "")
    notify("m", emoji = "not an emoji at all")
    notify("m", emoji = c("\U1F99A", "\U1F680"))
    notify("m", emoji = 1)
  })
})

test_that("the fallback message starts with the emoji", {
  hera::local_mock_kernel(capabilities = character())

  condition <- rlang::catch_cnd(notify("Shiny", emoji = "\U1F99A"), "message")
  expect_equal(conditionMessage(condition), "\U1F99A Shiny")
})

test_that("the message is sent as a plain string", {
  kernel <- hera::local_mock_kernel()

  notify(I("As is"))

  comm <- kernel$comms("r-jupyter.notifications")[[1]]
  expect_identical(kernel$sent(comm)[[1]]$data$message, "As is")
})

test_that("the type is sent as a plain string", {
  kernel <- hera::local_mock_kernel()

  notify("m", type = I("success"))

  comm <- kernel$comms("r-jupyter.notifications")[[1]]
  expect_identical(kernel$sent(comm)[[1]]$data$type, "success")
})

test_that("notify() sends when no frontend says what it supports", {
  kernel <- hera::local_mock_kernel()

  expect_no_condition(notify("Hello"), class = "jupyter_notification")
  expect_length(kernel$comms("r-jupyter.notifications"), 1)
})

test_that("notify() sends when a frontend shows notifications", {
  kernel <- hera::local_mock_kernel()
  kernel$frontend_announce(list(
    "r-jupyter.frontend-capabilities" = list(protocols = list(1L)),
    "r-jupyter.notifications" = list(protocols = list(1L))
  ))

  expect_no_condition(notify("Hello"), class = "jupyter_notification")
  expect_length(kernel$comms("r-jupyter.notifications"), 1)
})

test_that("notify() is a message when no frontend shows notifications", {
  kernel <- hera::local_mock_kernel()
  kernel$frontend_announce(list(
    "r-jupyter.frontend-capabilities" = list(protocols = list(1L))
  ))

  expect_message(
    notify_success("Deployed", emoji = "🚀"),
    "🚀 Deployed",
    class = "jupyter_notification"
  )
  expect_length(kernel$comms("r-jupyter.notifications"), 0)

  # A frontend that speaks another version of the protocol doesn't show it.
  kernel$frontend_announce(
    list(
      "r-jupyter.frontend-capabilities" = list(protocols = list(1L)),
      "r-jupyter.notifications" = list(protocols = list(2L))
    ),
    connection = "other"
  )
  expect_message(notify("Hello"), class = "jupyter_notification")

  # Once a frontend that shows them connects, notifications go to it.
  kernel$frontend_announce(
    list("r-jupyter.notifications" = list(protocols = list(1L))),
    connection = "third"
  )
  expect_no_condition(notify("Hello"), class = "jupyter_notification")
  expect_length(kernel$comms("r-jupyter.notifications"), 1)
})
