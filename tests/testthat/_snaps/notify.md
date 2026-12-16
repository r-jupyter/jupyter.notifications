# the message must be a single string

    Code
      notify(1)
    Condition
      Error in `notify()`:
      ! `message` must be a single string, not a number.
    Code
      notify(c("a", "b"))
    Condition
      Error in `notify()`:
      ! `message` must be a single string, not a character vector.
    Code
      notify(NA_character_)
    Condition
      Error in `notify()`:
      ! `message` must be a single string, not a character `NA`.

# the type must be one of the protocol's

    Code
      notify("m", type = "fireworks")
    Condition
      Error in `notify()`:
      ! `type` must be one of "default", "info", "success", "warning", "error", or "peacock", not "fireworks".
    Code
      notify("m", type = c("default", "info", "success", "warning", "error"))
    Condition
      Error in `notify()`:
      ! `type` must be a single string, not a character vector.

