# AGENTS.md

Instructions for coding agents and contributors.

## What this is

The R package `jupyter.notifications`: notifications from R to Jupyter
frontends, through the [xeus-r](https://github.com/jupyter-xeus/xeus-r)
kernel. The JupyterLab extension
[jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications)
shows them.

- `R/notify.R`: `notify()`, and the comm that carries a notification.
- `R/progress.R`: `notify_progress()` and its handle, an R6 class holding
  the notification's comm.
- `R/emoji.R`: checking emoji.
- `R/id.R`: notification ids.
- `PROTOCOL.md`: the protocol between R and frontends.

## Build and check

```r
devtools::document()
devtools::test()
devtools::check()
```

Format with [Air](https://posit-dev.github.io/air/) (`air format .`); CI
checks it.

## Invariants

- `PROTOCOL.md` is the contract with frontend extensions, released
  separately. It lives here: the R package defines the protocol, frontends
  implement it. A change that an older side would misunderstand gets a new
  version (`notification_protocol_version`), and PROTOCOL.md changes first.
- The API doesn't depend on JupyterLab: no JupyterLab names or options in
  R's arguments.
- The package uses the kernel only through
  [hera](https://github.com/r-jupyter/hera)'s exported functions. Tests use
  `hera::local_mock_kernel()`.
- A notification never writes to the cell's output, and R never waits for
  the frontend.
- Notifying doesn't change R's random number generator state.
- It must load and work outside a kernel.
- `R (>= 4.5.0)` in DESCRIPTION and the oldest R in
  `.github/workflows/R-CMD-check.yaml` change together.

## The website

https://r-jupyter.github.io/jupyter.notifications/, built by pkgdown with the r-jupyter
template, [jupyter.pkgdown](https://github.com/r-jupyter/jupyter.pkgdown),
and published by the pkgdown workflow from main. `_pkgdown.yml` holds only
what is this package's own: its URL, reference sections and articles. The article `vignettes/articles/extension.Rmd` explains how the package relates to its JupyterLab extension, with `jupyter.pkgdown::extension_card()`; it is on the site, not in the package.

The article `vignettes/articles/tour.Rmd` goes through the extension's
example notebook. Its screenshots, in `vignettes/articles/figures/`, in
JupyterLab's light and dark themes, are taken from that notebook by the
extension's preview, in a checkout of
[jupyterlab-r-notifications](https://github.com/r-jupyter/jupyterlab-r-notifications):
`MEDIA_DIR=<this package>/vignettes/articles/figures pixi run media`. Take
them again there, rather than by hand, when the notebook or how
notifications look changes.

The figures of `vignettes/articles/progress.Rmd`, in light and dark, are
taken by the preview, which has the packages and extensions together, in a
checkout of [preview](https://github.com/r-jupyter/preview):
`MEDIA_DIR=<folder> pixi run -e additional media` writes them to
`<folder>/jupyter.notifications/`. The code of the cells is in its
`ui-tests/tests/articles.spec.ts`: change it with the article's.
