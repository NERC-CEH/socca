# Using the socca Shiny app

``` r

library(socca)
```

## Purpose of this page

socca includes a point-and-click app for building a `socca` object from
raw survey data and estimating carbon stock, without writing any R code
yourself. This page is a step-by-step guide to it. It’s a companion to
[`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md),
which walks through the same raw-data-to-estimate route in R code
directly - read that page first if you’d like to understand *why* each
step works the way it does; this page instead shows *where to click* to
do the same thing through the app.

The app is a standalone, single-session tool: nothing you do in it is
saved anywhere except what you explicitly choose to download along the
way. Closing the browser tab, or clicking “Exit” in the sidebar, ends
the session with nothing left behind.

## Launching the app

``` r

library(socca)
run_socca_app()
```

This opens the app in your web browser. The app has two tabs, listed in
the sidebar: **Build a socca object** and **Estimate carbon stock**. The
second tab starts out greyed out - it becomes available once you’ve
built or loaded an object in the first.

## Building a socca object

The “Build a socca object” tab walks through seven steps, one at a time,
with “Back”/“Continue” buttons to move between them.

### Step 1: Load data

Three ways to start:

- **Upload my own CSV file** - a flat file, one row per depth interval
  per core, with site and core information repeated across each core’s
  rows (see
  [`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)
  for what this shape looks like and why it needs reshaping).
- **Use bundled example data** - a small, real, four-site slice of
  soil-carbon survey data that ships with the package. A good way to try
  the app out before using your own data.
- **I already have a socca object (.rds)** - if you’ve built one before
  (in this app, or with
  [`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md)
  directly in R) and saved it, upload it here to skip straight to the
  Estimate tab.

Once a file loads, a preview of the first few rows appears so you can
check it looks right before continuing.

### Step 2: Map columns

socca expects specific pieces of information - a core identifier, a
depth, a land use, and so on - and your file’s columns won’t necessarily
be named to match. This step asks you to match each field socca needs to
a column in your file, via a dropdown next to each one; a few sample
values from whichever column you pick are shown alongside it, so you can
check you’ve matched the right one. Fields marked with a red asterisk
are required.

One field is a little different: you need at least two of `rho_fe`
(fine-earth bulk density), `rho_c` (carbon density) and `f_obs` (carbon
fraction), not necessarily all three - these three are related
(`rho_c = f_obs * rho_fe`), so if your file has any two of them, the app
works out the third for you later on. If your file happens to have all
three, they’re all used as given.

### Step 3: Map land use to socca’s vocabulary

socca only recognises four land-use categories: woods, crops, grass, and
rough. Your file’s own land-use labels probably won’t already be these
exact words (e.g. “improved grassland” rather than “grass”) - this step
lists every distinct label found in your file and asks you to assign
each one to the matching category.

### Step 4: Units

For each numeric column you mapped in step 2, choose the unit it’s
actually recorded in (e.g. depth in cm rather than m) - the app converts
everything to socca’s own standard units. If you only mapped two of the
three carbon-density-related columns, the third is calculated here too,
once everything is in the right units, and the app tells you which one
it worked out.

### Step 5: Select scope

A `socca` object always represents a single site, so this step asks
which one. If your file covers more than one, pick it from the dropdown.

Real survey data sometimes has one site covering more than one land
use - different fields or plots that happen to share a site identifier
(this is genuine, not a data problem; see
[`vignette("building-a-socca-object")`](https://nerc-ceh.github.io/socca/articles/building-a-socca-object.md)
for a worked example). If the site you picked is like this, the app
shows you the land uses present and lets you narrow down to just one -
recommended if you want a land-use-specific result, but not required.

### Step 6: Land-use history (optional)

Only needed if you want to estimate *change* in carbon stock over time
later on - skip this if you only want a stock estimate at a single point
in time. If you do have a land-use history to provide, this step gives
you an editable table of year/land-use pairs (pre-filled from your
data’s own survey years as a starting point), with buttons to add more
rows. The app checks that your history covers up to your latest survey
year, and offers to add a row for you if it doesn’t.

### Step 7: Review & build

A summary of what’s about to be built, followed by a **Build object**
button. This is the point where the app actually assembles everything
into a `socca` object - if anything about your data doesn’t fit (for
instance, a real land-use conflict
[`socca()`](https://nerc-ceh.github.io/socca/reference/socca.md) can’t
resolve on its own), you’ll see the actual error message here rather
than the object silently being wrong.

Once built, you can:

- Download the object itself as a `.rds` file, to reuse later (in this
  app, or in R directly).
- Click **Continue to Estimate** to move straight to estimating carbon
  stock.
- Click **Start over** to reset and begin again.

## Estimating carbon stock

The “Estimate carbon stock” tab shows a short summary of the loaded
object, then lets you configure and run a fit.

### Configure & run

- **Model**: a single point-in-time estimate is always available;
  estimating *change* between two points in time is only offered if the
  object has a land-use history (built in step 6, or already present in
  an object you uploaded).
- For a single point-in-time estimate, pick the **survey year** from a
  dropdown (only real survey years are valid). For a change estimate,
  enter the **from** and **to** years directly - these don’t need to be
  exact survey years, since the change model reads the estimate off a
  continuously reconstructed trajectory.
- **psi**, **prior type**, and **z1** control the underlying statistical
  model - see
  [`vignette("estimating-carbon-stock")`](https://nerc-ceh.github.io/socca/articles/estimating-carbon-stock.md)
  for what each of these means.
- **n_iter** controls how long the fit runs for - more iterations give a
  more precise result but take longer. The app’s own default is
  deliberately lower than the package’s own non-interactive default, for
  a faster, still-reasonable result; raise it before treating a result
  as final.

Clicking **Run** clears any previous results and shows “Estimating -
please wait” while it works. Depending on `n_iter`, this can take
anywhere from a few seconds to a minute or more, during which the app
won’t respond to anything else - this is expected, not a fault.

### Results

Once a fit completes, you’ll see:

- The same text output R’s own
  [`print()`](https://rdrr.io/r/base/print.html)/[`summary()`](https://rdrr.io/r/base/summary.html)
  would give.
- A convergence badge, based on the fit’s potential scale reduction
  factor (a standard MCMC convergence diagnostic) - green if it looks
  converged, amber if you should consider raising `n_iter`.
- Four plots, matching
  [`plot.socca_fit()`](https://nerc-ceh.github.io/socca/reference/plot.socca_fit.md)’s
  own views: a trace plot, a posterior distribution (choose which
  parameter to look at), a trajectory plot (change model only), and a
  depth profile. For the depth profile under the change model, only
  years that were actually surveyed can be shown, even if you asked to
  report change over a wider range - a year with no real data has
  nothing to draw a depth profile from.
- Download buttons for the fit object itself, the raw posterior draws
  (as a CSV), a plain-text summary, and each plot individually.

You can also upload a previously-downloaded fit (`.rds`) directly, to
look at its results again without re-running anything.

## Ending a session

Click **Exit** in the sidebar to close the app. As always, nothing
persists afterwards except whatever you’ve downloaded.
