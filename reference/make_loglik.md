# Build a closure computing the single-survey model's log-likelihood

[`BayesianTools::createBayesianSetup()`](https://rdrr.io/pkg/BayesianTools/man/createBayesianSetup.html)
calls its likelihood function as `function(v_theta)` alone, with no way
to pass extra arguments - the observations, `z1`, `sigma`, and the
parameter-name-to-position mapping have to be available some other way.
This factory captures them in a closure instead: the returned function
has exactly the one-argument shape `BayesianTools` requires, but can
still see the values it was built with. (The previous approach read
these as bare free variables resolved from `.GlobalEnv` - that only
worked by the accident of the likelihood function being
[`source()`](https://rdrr.io/r/base/source.html)d at a script's top
level, and cannot work once it lives in a package namespace.)

## Usage

``` r
make_loglik(dt, z1, sigma, v_names_p)
```

## Arguments

- dt:

  observations, with columns `z`, `f_obs`, `rho_fe`

- z1:

  the profile depth to consider, in m

- sigma:

  assumed sd of the carbon-fraction measurement error

- v_names_p:

  `v_theta`'s parameter names, in order (`c("log_S", "beta", "gamma")`)

## Value

a function of `v_theta` alone, suitable for
[`BayesianTools::createBayesianSetup()`](https://rdrr.io/pkg/BayesianTools/man/createBayesianSetup.html)
