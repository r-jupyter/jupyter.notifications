progress_messages <- function(kernel, handle) {
  comm <- Filter(
    function(comm) kernel$sent(comm)[[1]]$data$id == handle$id,
    kernel$comms("r-jupyter.notifications")
  )[[1]]
  kernel$sent(comm)
}

test_that("notify_progress() keeps its comm open, and update() sends on it", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  n$update(progress = 0.5)
  n$update("Models fitted", type = "success")

  sent <- progress_messages(kernel, n)
  expect_equal(
    vapply(sent, function(message) message$type, character(1)),
    c("open", "send", "send")
  )
  expect_equal(
    sent[[1]]$data,
    list(
      version = 1L,
      id = n$id,
      message = "Fitting models",
      type = "in-progress"
    )
  )
  expect_equal(sent[[2]]$data, list(method = "update", progress = 0.5))
  expect_equal(
    sent[[3]]$data,
    list(method = "update", message = "Models fitted", type = "success")
  )
  expect_length(kernel$outputs(), 0)
})

test_that("notify_progress() sends an initial progress", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Reading", progress = 0)

  expect_equal(progress_messages(kernel, n)[[1]]$data$progress, 0)
})

test_that("dismiss() sends dismiss, closes the comm, and ends the handle", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  expect_invisible(n$dismiss())

  sent <- progress_messages(kernel, n)
  expect_equal(
    vapply(sent, function(message) message$type, character(1)),
    c("open", "send", "close")
  )
  expect_equal(sent[[2]]$data, list(method = "dismiss"))
  expect_snapshot(
    error = TRUE,
    transform = function(lines) gsub('"[0-9a-f]+-[0-9]+"', '"<id>"', lines),
    {
      n$update(progress = 1)
      n$dismiss()
    }
  )
})

test_that("update() with nothing to change sends nothing", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  n$update()

  expect_length(progress_messages(kernel, n), 1)
})

test_that("update() checks its arguments", {
  hera::local_mock_kernel()
  n <- notify_progress("Fitting models")

  expect_snapshot(error = TRUE, {
    n$update(progress = 2)
    n$update(progress = NA_real_)
    n$update(type = "fireworks")
    n$update(message = 1)
    notify_progress("m", progress = -1)
  })
})

test_that("update() takes the in-progress type back", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  n$update("Almost", type = "warning")$update(type = "in-progress")

  sent <- progress_messages(kernel, n)
  expect_equal(sent[[3]]$data, list(method = "update", type = "in-progress"))
})

test_that("without comms, messages and types are signalled, progress isn't", {
  hera::local_mock_kernel(capabilities = character())

  expect_message(
    n <- notify_progress("Fitting models"),
    "Fitting models",
    class = "jupyter_notification"
  )
  expect_no_message(n$update(progress = 0.5))

  condition <- rlang::catch_cnd(n$update(type = "success"), "message")
  expect_equal(conditionMessage(condition), "Fitting models")
  expect_equal(condition$notification_type, "success")

  expect_no_message(n$dismiss())
})

test_that("handles print their id and state", {
  hera::local_mock_kernel()
  n <- notify_progress("Fitting models")

  expect_output(
    print(n),
    paste0("<jupyter_notification_handle ", n$id, ", shown>"),
    fixed = TRUE
  )
  n$dismiss()
  expect_output(print(n), "dismissed>", fixed = TRUE)
})

test_that("updates send plain strings", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress(I("Fitting"))
  n$update(I("Fitted"), type = I("success"))

  sent <- progress_messages(kernel, n)
  expect_identical(sent[[1]]$data$message, "Fitting")
  expect_identical(sent[[2]]$data$message, "Fitted")
  expect_identical(sent[[2]]$data$type, "success")
})

test_that("updates can change the emoji", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting", emoji = "\u23F3")
  n$update("Fitted", type = "success", emoji = "\u2705")

  sent <- progress_messages(kernel, n)
  expect_equal(sent[[1]]$data$emoji, "\u23F3")
  expect_equal(sent[[2]]$data$emoji, "\u2705")
})

test_that("without a frontend to show it, a progress notification is messages", {
  kernel <- hera::local_mock_kernel()
  kernel$frontend_announce(list(
    "r-jupyter.frontend-capabilities" = list(protocols = list(1L))
  ))

  expect_message(
    n <- notify_progress("Fitting models"),
    "Fitting models",
    class = "jupyter_notification"
  )
  expect_message(n$update(message = "Done"), "Done")
  expect_no_message(n$dismiss())
  expect_length(kernel$comms("r-jupyter.notifications"), 0)
})

test_that("release() closes the comm, and leaves the notification", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  n$update("Models fitted", type = "success")
  expect_invisible(n$release())

  sent <- progress_messages(kernel, n)
  expect_equal(
    vapply(sent, function(message) message$type, character(1)),
    c("open", "send", "close")
  )
  expect_error(n$update("More"), "was released")
  expect_output(print(n), "released")
})

test_that("a frontend that closes the comm doesn't stop the computation", {
  kernel <- hera::local_mock_kernel()

  n <- notify_progress("Fitting models")
  comm <- Filter(
    function(comm) kernel$sent(comm)[[1]]$data$id == n$id,
    kernel$comms("r-jupyter.notifications")
  )[[1]]
  kernel$frontend_close(comm)

  expect_no_error(n$update(progress = 0.5))
  expect_no_error(n$release())

  n <- notify_progress("Fitting models")
  comms <- kernel$comms("r-jupyter.notifications")
  kernel$frontend_close(comms[[length(comms)]])
  expect_no_error(n$dismiss())
})
