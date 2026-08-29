# Check that required suggested packages are installed

Verify that a set of suggested packages is available. If any are
missing, throws an informative error naming them, with an
[`install.packages()`](https://rdrr.io/r/utils/install.packages.html)
call the user can copy-paste.

## Usage

``` r
.check_suggests(pkgs, context = "this feature")
```

## Arguments

- pkgs:

  Character vector of package names to check.

- context:

  Character scalar describing the feature that needs them, used in the
  error message.

## Value

Invisibly `TRUE` if all packages are available; otherwise an error.
