# jupyter.notifications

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

An emoji, by its Unicode name, makes a notification stand out:

```r
notify("All tests pass", emoji = "peacock")
```

`notify_progress()` returns a handle, to follow a computation:

```r
n <- notify_progress("Fitting models")
n$update(progress = 0.5)
n$update("Models fitted", type = "success")
n$dismiss()
```

## Installation

```r
pak::pak("r-jupyter/jupyter.notifications")
```

It needs [hera](https://github.com/r-jupyter/hera) and the xeus-r kernel
0.12.0 or later, which are not released yet.

## Without the extension

- **In a frontend without the extension**, the notification is not shown,
  and R code runs the same. R can't tell whether a frontend showed it
  ([r-jupyter/hera#25](https://github.com/r-jupyter/hera/issues/25)).
- **Outside a kernel**, as in a terminal, `notify()` signals the
  notification as a message of class `jupyter_notification`.

## The protocol

R and the frontend talk over a comm, with a versioned protocol that doesn't
depend on JupyterLab: [PROTOCOL.md](PROTOCOL.md). Other frontends can
implement it.

This package is part of an experiment on building extensions on xeus-r and
hera: [r-jupyter/roadmap#7](https://github.com/r-jupyter/roadmap/issues/7).
