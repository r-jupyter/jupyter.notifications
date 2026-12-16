# jupyter.notifications 0.0.0.9000

* The package declares its feature in its `DESCRIPTION`, with the
  `Config/jupyter/*` fields: `jupyter::jupyter_sitrep()` reports notifications from
  them, and `jupyter.pkgdown::extension_card()` shows them.

* `notify()` shows a notification in the Jupyter frontend, over the
  `r-jupyter.notifications` comm, version 1 of the protocol (`PROTOCOL.md`).

* `notify(type =)`, and `notify_info()`, `notify_success()`, `notify_warning()`
  and `notify_error()`, show notifications of a type.

* `notify_progress()` returns a handle to the notification: `$update()`
  changes its message, type or progress, and `$dismiss()` removes it. The
  handle holds the notification's comm until it is dismissed.

* `emoji` shows an emoji with a notification:
  `notify("All tests pass", emoji = "🎉")`.
