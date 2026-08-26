# socca 0.2.0

* **Breaking**: a `socca` object now represents a single site, not a
  multi-site dataset. `site_id` is dropped from `dt_core`/`dt_landuse`/
  `dt_methods` (it's implied by the object); `dt_site` must have exactly
  one row.
* `dt_core$u` (and `dt_landuse$u`) is now a factor over a fixed canonical
  vocabulary (`woods`/`crops`/`grass`/`rough`), validated at construction.
* `dt_landuse` is now built from a sparse change-point input (`year`, `u`)
  and stored at annual resolution, with a new `i_u` column (chronological
  order of first appearance of each `u` value at this site) - it no longer
  stores the sparse `name_u` form separately.

# socca 0.1.0

* Initial release: the `socca` data object (`socca()`/`new_socca()`), holding
  soil organic carbon stock observations and metadata across five tables
  (`dt_obs`, `dt_core`, `dt_site`, `dt_landuse`, `dt_methods`), with
  referential-integrity validation and `print()`/`summary()` methods.
