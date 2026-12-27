# jupyter.notifications (development version)

# jupyter.notifications 0.1.0

First release: notifications from R in Jupyter, for xeus-r 1.0.0 and hera
1.0.0. It needs R 4.6.0 or later. JupyterLab shows the notifications with the
[jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications)
extension; outside a kernel, they are messages.

* `notify()` shows a notification while the cell is still running, and leaves
  nothing in its output. `notify_info()`, `notify_success()`,
  `notify_warning()` and `notify_error()` show one of that type.

* `notify_progress()` follows a computation. It returns a handle: `$update()`
  changes the notification's message, type or progress, `$dismiss()` removes
  it, and `$release()` leaves it as it is, once it is done.

* `actions`, a named list of functions, adds a button for each to a
  notification: a click runs its function in the R session.

* `emoji` shows an emoji with a notification, as in
  `notify("All tests pass", emoji = "🎉")` or, with the emoji package,
  `notify("All tests pass", emoji = emoji::emoji("tada"))`.

* The protocol between R and the frontend, version 1, is documented in
  [PROTOCOL.md](https://github.com/r-jupyter/jupyter.notifications/blob/main/PROTOCOL.md),
  for other frontends to implement.
