# ETL pipeline

Scripts that turn the raw sources in `data-raw/` into the datasets shipped in `data/` and `inst/extdata/`. The pipeline is orchestrated by [`targets`](https://docs.ropensci.org/targets/) (see `_targets.R` in the project root).

Each script is responsible for a specific stage.

## Stages

| Stage | Script | What it does | Main output |
|---|---|---|---|
| 0 | `data-raw/source/*.R` | Pulls or reads each raw source, one script per source. | `data/<source>.rda` |
| 1 | `00-update_metadata.R` | Applies this year's manual changes (the change log) to last year's dictionary. | `data-raw/output/db_variables_{ref_year}_updated.rds` |
| 2 | `01-extraction.R` | Checks the extracted indicators against the dictionary, assigns each variable's `etl_source`, builds the final dictionary. | `data/db_variables.rda`, `data/db_variables_final.rda`, `data/family_order.rda`, `data-raw/input/cliar/db_variables/db_variables_{ref_year}.rds` |
| 2 | `01.1-extraction_quality_control.R` | Compares the new extraction against the previous pipeline's output. | Console report only |
| 3 | `02-compiled_indicators_panel.R` | Compiles every indicator into one country-year panel. | `inst/extdata/compiled_indicators.rds` |
| 3 | `02.1-compiled_indicators_quality_control.R` | Global checks on the panel, including consistency with the previous `compiled_indicators.rds`. | Console report only |
| 4 | `03-ctf_transformations.R` | Computes closeness to frontier (CTF), static and dynamic. | `data-raw/output/static_ctf_pre_quality.rds`, `data-raw/output/dynamic_ctf_pre_quality.rds` |
| 4 | `03.1-ctf_quality_control.R` | Quality checks and figures for the CTF scores. | `data/closeness_to_frontier_*.rda`, figures in `data-raw/output/figures/` |
| 5 | `04-map_indicators.R` | Builds the indicators map for the Shiny app. | `inst/extdata/indicators_map.rds` |

`main.R` sources the stage scripts in order, if you prefer to run it without `targets`. `coverage-check/` holds a standalone coverage report and is not part of the pipeline.

## Running the ETL

From the project root:

```r
targets::tar_make()        # run what is outdated
targets::tar_visnetwork()  # see the dependency graph
```

`targets` tracks each script's content and each input file, so editing a script or replacing an input only reruns the targets that depend on it. Alternatively, run `etl/main.R` to source every stage in order.

## The reference year

`ref_year` is the year of the dictionary being produced. It is defined once at the top of **both** `_targets.R` and `etl/main.R`; the scripts do not define it themselves. 

The following file names are built from this reference year:

| File | Role |
|---|---|
| `data-raw/input/cliar/db_variables/db_variables_{ref_year - 1}.rds` | Input to `00-update_metadata.R`: last year's final dictionary. |
| `data-raw/output/db_variables_{ref_year}_updated.rds` | Output of `00-update_metadata.R`, input to `01-extraction.R`. |
| `data-raw/input/cliar/db_variables/db_variables_{ref_year}.rds` | Output of `01-extraction.R`: this year's snapshot, and next year's starting point. |

## Yearly update, step by step

1. **Set the year.** Change `ref_year` in `_targets.R` and in `etl/main.R` (for example `2026` to `2027`). Keep the two in sync.
2. **Check the starting dictionary exists.** `db_variables_{ref_year - 1}.rds` must be in `data-raw/input/cliar/db_variables/`. It is the snapshot written by last year's run.
3. **Archive last year's change log.** Copy the entries in section 1 of `00-update_metadata.R` to `data-raw/input/cliar/db_variables/changelog_{ref_year - 1}.R`, then remove them from `00-update_metadata.R`.
4. **Write this year's change log.** In section 1 of `00-update_metadata.R`, record each dictionary change as a numbered entry (1.1, 1.2, ...). Typical changes are adding indicators with `addnew_db_variables()` or changing benchmark flags. Do not set `etl_source` here; step 2 of the pipeline derives it from the data.
5. **Refresh the manual inputs.** Some sources have no live download and need the developer to place or update a file. Replace these when a new release is out:
   - `data-raw/input/cliar/CLIAR_Metadata_Prod_D360.xlsx` (read by `d360_efi_api.R`)
   - `data-raw/input/debt_transparency/` (one CSV per year)
   - `data-raw/input/fraser/` and `data-raw/input/wb/fcv.xlsx`
   - `data-raw/input/csc/csc_variables.xlsx`
   - `data-raw/input/pmr/url.txt` and `data-raw/input/epl/epl`
   - `data-raw/input/wb/worldmap_url.txt` and `data-raw/input/wb/disputedareas_url.txt`
   - `data-raw/input/cliar/db_variables.xlsx` and the PEFA CSV in `data-raw/input/pefa_assessments/`

   If a source changes its file name, update the matching path in `_targets.R`.
6. **Run the pipeline.** `targets::tar_make()`.
7. **Resolve extraction warnings.** `01-extraction.R` prints two kinds of message you need to act on:
   - *Mismatched indicators*: a column in a dataset that is not in the dictionary. Either the source renamed it (record the change in `00-update_metadata.R`) or it is out of scope (drop it in the source script).
   - *Dictionary variables in no dataset*: a variable the dictionary lists but no source provides. Fix the source script, or remove the variable in the change log.
8. **Review the quality-control output.** Read the console reports from `01.1`, `02.1` and `03.1`, and look at the figures in `data-raw/output/figures/`.
9. **Review the diff.** The pipeline overwrites files in `data/` and `inst/extdata/`. Check `git diff --stat` and confirm only the datasets you expected to change did.
10. **Document and commit.** Regenerate docs if any `data.R` entries changed (`devtools::document()`), bump the package version with `usethis::use_version()`, and commit.

## Notes

- Stages 0 and 2 write to `data/` through `usethis::use_data()`. `01-extraction.R` reads every dataset there by name, so a new source is picked up automatically once its `.rda` exists.
- `etl/` is listed in `.Rbuildignore`, so none of this ships in the installed package.
- To add a new source: write `data-raw/source/<name>.R`, add a `format = "file"` script target plus a `source_script_env()` target in `_targets.R`, and add the object to the `extraction_env` block so it runs before the dictionary check.
