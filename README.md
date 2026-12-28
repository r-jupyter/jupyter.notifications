# jupyter.notifications <img src="man/figures/logo.png" align="right" height="139" alt="" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/r-jupyter/jupyter.notifications/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/r-jupyter/jupyter.notifications/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

Notifications from R to Jupyter frontends, through the
[xeus-r](https://github.com/jupyter-xeus/xeus-r) kernel.

```r
jupyter.notifications::notify("Hello, JupyterLab!")
```

In JupyterLab, the
[jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications)
extension shows them with JupyterLab's own notifications. They leave nothing
in the notebook, and they show while the cell is still running:

```r
for (file in files) {
  import(file)
  notify(paste("Imported", file))
}
```

Notifications have a type, which the frontend shows:

```r
notify("Data imported", type = "success")

notify_info("Starting computation")
notify_success("Computation complete")
notify_warning("Missing observations")
notify_error("Computation failed")
```

An emoji makes a notification stand out:

```r
notify("All tests pass", emoji = "🎉")
```

The [emoji](https://emilhvitfeldt.github.io/emoji/) package gives one from its
name:

```r
notify("All tests pass", emoji = emoji::emoji("tada"))
```

`notify_progress()` returns a handle, to follow a computation:

```r
n <- notify_progress("Fitting models")
n$update(progress = 0.5)
n$update("Models fitted", type = "success")
n$dismiss()
```

With `actions`, a notification asks the user to choose, with a button for
each. Clicking one runs its function in the R session, between cells; the
frontend only says which button was clicked:

```r
notify_warning(
  "Which filter() would you like to use?",
  actions = list(
    "Prefer dplyr" = function() conflicted::conflicts_prefer(dplyr::filter),
    "Prefer stats" = function() conflicted::conflicts_prefer(stats::filter)
  )
)
```

## Installation

jupyter.notifications is on conda-forge, as `r-jupyter.notifications`, and so
is the JupyterLab extension that shows the notifications,
`jupyterlab-r-notifications`. With [Pixi](https://pixi.sh), in a project that
uses conda-forge:

```bash
pixi add xeus-r jupyterlab r-jupyter.notifications jupyterlab-r-notifications
```

or with conda:

```bash
conda install -c conda-forge xeus-r jupyterlab r-jupyter.notifications jupyterlab-r-notifications
```

For the development version, from R:

```r
pak::pak("r-jupyter/jupyter.notifications")
```

It needs xeus-r 1.0.0 and hera 1.0.0, or later.

In [JupyterLite](https://jupyterlite.readthedocs.io), both come from
conda-forge too: add `r-jupyter.notifications` to the environment of the
kernel, and install `jupyterlab-r-notifications` where you build the site.
[r-jupyter/notebooks](https://github.com/r-jupyter/notebooks/blob/main/1.0.0/pixi.toml)
is an example.

## Without the extension

- **In a frontend without the extension**, the notification is not shown,
  and R code runs the same. A frontend with another
  extension of r-jupyter tells the kernel what it supports: when none
  shows notifications, `notify()` signals a message instead, as outside a
  kernel. Otherwise, R can't tell whether a frontend showed it.
- **Outside a kernel**, as in a terminal, `notify()` signals the
  notification as a message of class `jupyter_notification`.

## The protocol

R and the frontend talk over a comm, with a versioned protocol that doesn't
depend on JupyterLab: [PROTOCOL.md](PROTOCOL.md). Other frontends can
implement it.

This package is part of an experiment on building extensions on xeus-r and
hera: [r-jupyter/roadmap#7](https://github.com/r-jupyter/roadmap/issues/7).
