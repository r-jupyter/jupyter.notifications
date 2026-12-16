# dismiss() sends dismiss, closes the comm, and ends the handle

    Code
      n$update(progress = 1)
    Condition
      Error in `n$update()`:
      ! Notification "<id>" was dismissed.
    Code
      n$dismiss()
    Condition
      Error in `n$dismiss()`:
      ! Notification "<id>" was dismissed.

# update() checks its arguments

    Code
      n$update(progress = 2)
    Condition
      Error in `n$update()`:
      ! `progress` must be a number between 0 and 1, or `NULL`.
    Code
      n$update(progress = NA_real_)
    Condition
      Error in `n$update()`:
      ! `progress` must be a number between 0 and 1, or `NULL`.
    Code
      n$update(type = "fireworks")
    Condition
      Error in `n$update()`:
      ! `type` must be one of "default", "info", "success", "warning", "error", "peacock", or "in-progress", not "fireworks".
    Code
      n$update(message = 1)
    Condition
      Error in `n$update()`:
      ! `message` must be a single string, not a number.
    Code
      notify_progress("m", progress = -1)
    Condition
      Error in `notify_progress()`:
      ! `progress` must be a number between 0 and 1, or `NULL`.

