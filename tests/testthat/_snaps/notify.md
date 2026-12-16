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
      ! `type` must be one of "default", "info", "success", "warning", or "error", not "fireworks".
    Code
      notify("m", type = c("default", "info", "success", "warning", "error"))
    Condition
      Error in `notify()`:
      ! `type` must be a single string, not a character vector.

# the emoji must be one, or the name of one

    Code
      notify("m", emoji = "pecock")
    Condition
      Error in `notify()`:
      ! `emoji` must be an emoji, or the name of one, not "pecock".
      i Did you mean "peacock"?
    Code
      notify("m", emoji = "not an emoji at all")
    Condition
      Error in `notify()`:
      ! `emoji` must be an emoji, or the name of one, not "not an emoji at all".
    Code
      notify("m", emoji = c("peacock", "rocket"))
    Condition
      Error in `notify()`:
      ! `emoji` must be a single string, not a character vector.

