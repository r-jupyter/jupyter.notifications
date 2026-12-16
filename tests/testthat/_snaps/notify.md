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

