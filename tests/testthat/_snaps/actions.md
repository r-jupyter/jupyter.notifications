# actions are checked

    Code
      notify("x", actions = function() NULL)
    Condition
      Error in `notify()`:
      ! `actions` must be a named list of functions, not a function.
    Code
      notify("x", actions = list(function() NULL))
    Condition
      Error in `notify()`:
      ! Each of `actions` must have a name: the label of its button.
    Code
      notify("x", actions = list(a = function() NULL, function() NULL))
    Condition
      Error in `notify()`:
      ! Each of `actions` must have a name: the label of its button.
    Code
      notify("x", actions = list(a = "q()"))
    Condition
      Error in `notify()`:
      ! `actions` must be a named list of functions, not a list.
    Code
      notify("x", actions = list(a = function() NULL, a = function() NULL))
    Condition
      Error in `notify()`:
      ! The names of `actions` must be unique: "a" is repeated.

