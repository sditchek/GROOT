# GROOT-H observation-space diagnostics

## What it is and when to use it

**Forecast verification decides whether an experiment is better. These diagnostics explain why.**

The tool reads the DA system's diag files and shows two things for each type of conventional observation:

- **What the DA did with the obs:** how many were assimilated, monitored or rejected, and for what reason.
- **How well the model fits the obs,** before the analysis (O-B) and after it (O-A), in one run or compared across several.

Use it alongside GROOT's track and intensity verification, for example to see what a denied or added obs type changed. It doesn't change any of GROOT's own output.

## Turning it on

Set two flags in `editverif.m`, just after `identgraphicsconv`. Both are off (0) by default.

| Flag set to 1 | What you get |
|---|---|
| `identobsdiag` | One data file per TC, the per-TC figures (plots 2, 3, 4, 6, 7 and 8), and the composites |
| `identgraphicsobsdiag` | Also a figure for each cycle (plots 4 and 5). Needs `identobsdiag=1` |

Then run GROOT as usual. Composites are made only in a GROOT run with `identcase=0` and more than one TC.

**JEDI diags only.** You need `identhafsmodel=1`, `identdasystem='jedi'` and `identconv=1`. With GSI diags the tool stops with an error.

**Run time.** Most figures take 1-3 seconds each. Plot 5's maps take about 3 seconds each, plus about 15 seconds per cycle for the map background. Two runs, 11 obs types and 50 cycles can make 1,100 maps, or a little over an hour. For a long TC, leave `identgraphicsobsdiag=0` unless you need the per-cycle figures. These times are from a Windows PC; Hera may differ.

## Inputs

The tool uses the experiments, TCs and obs types already in your namelist.

**Obs types.** These are GROOT's six obs-type arrays. To add a type, add one element to each:

| Array | What it holds |
|---|---|
| `identconvid_filename` | End of the diag file name, e.g. `_conventional_air_hdob_136t` |
| `identconvobstype` | Obs type number, e.g. 136 |
| `identconvobssubtype` | Subtype number (0 for JEDI) |
| `identsubtypekeep` | Whether to separate subtypes |
| `identconvobscolors` | Color in GROOT's own obs plots |
| `identconvobslegend` | Name used in titles and file names, e.g. `T-HDOBS` |

**File id.** Titles give the obs type's name, then its file id: "T-HDOBS (136t)". The id is the last part of the diag file name, so temperature (136t) and humidity (136q) from the same instrument are easy to tell apart.

**Reference run.** Plot 7 compares each run with GROOT's baseline, `identexpsigimp`.

**Layers.** Plots 6 and 7 group obs into 50 hPa layers from 50 to 1100 hPa.

**Winds.** Plots 4 and 5 use wind speed. Plots 3, 6, 7 and 8 combine u and v.

## Vocabulary

| Term | Meaning |
|---|---|
| O-B | Observation minus background: the fit before the analysis |
| O-A | Observation minus analysis: the fit after it |
| **ASM** | Assimilated (QC flag 0) |
| **MON** | Monitored: passed QC but wasn't assimilated, e.g. a denied type (QC flag 1) |
| **REJ: thinned** | Removed by thinning (QC flag 16) |
| **REJ: gross** | Failed the gross check: too far from the background (QC flag 19) |
| **REJ: OOB \| domain** | Value out of bounds, or outside the domain (QC flag 12) |
| **REJ: other** | Any other QC flag |
| **Matched** | The same ob, ASM or MON in every run |
| **Matched + REJ** | The same ob, ASM, MON or REJ: gross in every run |
| **% skill** | 100 x (1 - experiment / reference), using O-B RMS. Positive means the experiment fits the obs better |

**Which obs each plot uses, and why:**

| Obs used | Plots | Why |
|---|---|---|
| All obs in the diag | 2 | Shows what happened to every ob |
| ASM | 3, 4, 5, and the ASM parts of 6 and 8 | Describes one run: the obs it actually used |
| Matched | 7, and the Matched parts of 6 and 8 | Compares runs fairly: the same obs in each |
| Matched + REJ | 8 | Adds back obs that a gross check removed in some runs |

## The plots

Each obs type gets its own figures. Plot 1 is GROOT's existing assimilated-obs graphic, so these start at 2.

| Plot | Per cycle | Per TC | Composite |
|---|---|---|---|
| 2 Observation status | | yes | yes |
| 3 Sawtooth | | yes | |
| 4 Histogram | yes | yes | yes |
| 5 Maps | yes | | |
| 6 Vertical profiles | | yes | yes |
| 7 Skill grid | | yes | yes |
| 8 Run comparison | | yes | yes |

In file names below, `<TC>` is e.g. `MELISSA13L25`, and `<type>` is the obs type's name without spaces or hyphens, e.g. `UVHDOBS`. Files are `.eps` or `.png`, set by `identeps`. In the header, `CYCLES: 1/2` means one of the TC's two cycles has obs in the figure.

**About the example images:** they show two cycles of Melissa (2025). In plots 6, 7 and 8, the runs other than OPER are made up to show the layout. They are not experiment results.

### Plot 2: Observation status

![Plot 2: observation status bars](README_images/plot2_status.png)

- **Shows:** the percent of obs that were ASM, MON or REJ (by reason), one bar per cycle.
- **How to read it:** the bar's end gives N, then ASM / MON / REJ in percent. `0 obs` means the diag file has none of this type. `no file` means there is no diag file. N counts the obs in the diag; some filters, such as the TDR gate-range check, remove obs before the diag is written.
- **Made:** per TC, one figure per run. On composites, each bar is a TC.
- **File:** `<TC>_convstatus_<run>_<type>`

### Plot 3: Sawtooth

![Plot 3: sawtooth](README_images/plot3_sawtooth.png)

- **Shows:** RMS (thick) and bias (thin) at each cycle, for all runs, with the number of ASM obs below.
- **How to read it:** each vertical line goes from O-B to O-A, so a long drop in RMS means the analysis moved a lot toward the obs. The slanted line to the next cycle shows how the fit changes from this analysis to the next background. Dashed lines cross cycles with no obs.
- **In this example** the two runs are identical, so one line hides the other.
- **Made:** per TC, one figure for all runs. No composite.
- **File:** `<TC>_convsawtooth_<type>`

### Plot 4: Histogram

![Plot 4: histogram](README_images/plot4_histogram.png)

- **Shows:** how O-B (blue) and O-A (orange) are distributed. Darker bars are where they overlap.
- **How to read it:** O-A should be narrower and closer to zero than O-B. A mean away from zero is a bias. The legend gives the percent of obs beyond the axis.
- **Made:** per TC and composite, one figure per run. Per cycle with `identgraphicsobsdiag=1`.
- **Files:** `<TC>_convhist_<run>_<type>`, and per cycle `<TC>_convhist_<cycle>_<run>_<type>`

### Plot 5: Maps

![Plot 5: maps](README_images/plot5_maps.png)

- **Shows:** each ob's value, O-B and O-A at its location, with range rings every 100 km.
- **How to read it:** green means the ob is higher than the model and orange to red means it is lower; the colors don't mean better or worse. Black outlines on the OBS map are obs that failed the gross check. Bias and RMSE use ASM obs only. `Outside map: N` counts obs beyond the map's edges.
- **Made:** per cycle only, one figure per run, with `identgraphicsobsdiag=1`.
- **File:** `<TC>_convmap_<cycle>_<run>_<type>`

### Plot 6: Vertical profiles

![Plot 6: vertical profile](README_images/plot6_profile.png)

- **Shows:** O-B (solid) and O-A (dashed) in each 50 hPa layer, for all runs. RMS and bias are separate figures, and so are ASM and Matched.
- **How to read it:** use the ASM figure to see how each run fits the obs it used, and the Matched figure to compare runs. N for each layer is on the right, in the runs' colors.
- **Made:** per TC and composite, one figure for all runs. Skipped for obs types with only one level.
- **Files:** `<TC>_convprofrms_ASM_<type>`, `<TC>_convprofrms_Matched_<type>`, `<TC>_convprofbias_ASM_<type>`, `<TC>_convprofbias_Matched_<type>`

### Plot 7: Skill grid

![Plot 7: skill grid](README_images/plot7_skillgrid.png)

- **Shows:** where a run's background fits the obs better or worse than the reference's, by 50 hPa layer and distance from the storm center.
- **How to read it:** green is better than the reference and red is worse. Each cell gives the % skill, then N in parentheses. White cells have no obs. The "All" row combines all the layers. Colors stop at ±20%, but the printed number is the actual value.
- **Made:** per TC and composite, one figure for each run except the reference. Needs at least two runs.
- **File:** `<TC>_convrpgrid_<run>_<type>`

### Plot 8: Run comparison

![Plot 8: run comparison](README_images/plot8_comparison.png)

- **Shows:** each run's overall O-B and O-A for ASM, Matched, and Matched + REJ obs. RMS and bias are separate figures.
- **How to read it:** compare runs using the Matched bars on the O-B side. If ASM and Matched tell different stories, the runs kept different obs. N for each bar is below, in the run's color.
- **In this example** the second run doesn't assimilate this type, so its ASM bars are missing (N of 0). It can still be compared using Matched.
- **Made:** per TC and composite, one figure for all runs.
- **Files:** `<TC>_convexpcomprms_<type>`, `<TC>_convexpcompbias_<type>`

### Composites

![Composite of plot 2](README_images/composite_status.png)

- **Shows:** plots 2, 4, 6, 7 and 8 for all TCs together. The header lists the number of TCs by year. In this example, the second TC is a made-up copy of Melissa.
- **How to read it:** the same way as the per-TC figures, but check which TCs supply most of the obs.
- **Made:** when GROOT makes its own composites, with more than one TC.
- **File:** the same names, starting with `COMP` instead of `<TC>`

### Fixed axis and color ranges

Plots 4 and 5 use the same ranges for every cycle, TC and run, so you can compare figures directly. Except for surface pressure, they come from the assimilated recon obs of 14 TCs in OPER.

| Variable | Plot 4 axis | Plot 5 OBS | Plot 5 O-B and O-A |
|---|---|---|---|
| Temperature | ±5 K | 215 to 305 K | ±3 K |
| Specific humidity | ±7 g/kg | 0 to 24 g/kg | ±4 g/kg |
| Wind speed | ±20 m/s | 0 to 80 m/s | ±12 m/s |
| Radial velocity | ±20 m/s | ±45 m/s | ±15 m/s |
| Surface pressure (provisional) | ±5 hPa | 940 to 1020 hPa | ±3 hPa |

Obs beyond a range still count in every statistic.

## Caveats

- **First cycle.** Experiments that warm-start from OPER's previous cycle have the same O-B as OPER at their first cycle. Including it can only make differences look smaller.
- **The background is after vortex initialization (VI).** O-B is therefore not a pure 6-h forecast check. Near the center, VI may shrink the differences between runs, so plot 7's inner columns may understate the impact.
- **Composites weight by ob.** A cycle with 15,000 radar obs counts far more than a cycle with a few hundred. GROOT's forecast statistics weight by case. Use plot 3 to see if one cycle dominates.
- **O-A is never a skill score.** The analysis is pulled toward the obs it assimilates, so denying a type, tightening obs errors or changing the gross check changes O-A by design. Judge runs by O-B.
- **QC changes the sample.** ASM mixes "fits better" with "kept different obs". If ASM and Matched disagree, QC is driving the difference.
- **Small samples are shown, not hidden.** Check N before reading much into a layer, cell or cycle.

## Output and log messages

| Output | Location |
|---|---|
| Per-TC and per-cycle figures | The TC's `TRACKINT/` folder, with GROOT's own figures |
| Composites | `RESULTS/<experiments>/VERIFICATION/OBSDIAG/COMP_*` |
| Data, one file per TC | `RESULTS/<experiments>/VERIFICATION/OBSDIAG/<TC>_obsdiag.mat` |
| Log, each TC | `output/OUTPUT_VERIF_<n>.txt` |
| Log, composites | `output/OUTPUT_VERIF_COMPOSITE.txt` |

The columns in the data file are described at the top of `scripts/obsdiag_tc.m`.

**If figures are missing,** check both the logs and GROOT's `slurm-*.out` files before you rerun GROOT, because `runverif.ksh` deletes the slurm files at the start of each run (line 75). MATLAB errors, such as "Unrecognized function or variable", can appear only in `slurm-*.out`, not in `output/OUTPUT_VERIF_*.txt`.

**The tool's messages** (progress and warnings) are in `output/OUTPUT_VERIF_<n>.txt`, not in `slurm-*.out`.

Search the logs for `obsdiag`:

| Message | Meaning |
|---|---|
| `obsdiag matching <type>: N cycles with a file in every run, M dropped` | Only the N cycles are used for Matched. The lines below it give the counts for each cycle |
| `type <type> absent in run <run>` | That run has no usable obs of this type, so nothing can be matched |
| `obsdiag plot 4: ... no ASM obs, no figure` | Normal if the run didn't assimilate this type |
| `obsdiag plot 6: ... skipped (single level or no obs)` | Normal for surface obs |
| `obsdiag plot 7: reference <run> is not a run here; using <run>` | Check `identexpsigimp` |
| `obsdiag plot 6 warning` or `plot 7 warning: ... outside 50-1100 hPa not shown` | Some obs are above or below the plotted layers |
| Any other `obsdiag plot ... warning` | Text doesn't fit on the figure, usually because of a long name or many runs |

These are errors, and the tool makes no output for that TC or composite until they are fixed:

| Message | What to do |
|---|---|
| `obs-space diagnostics need JEDI diags` | Set `identdasystem='jedi'`, or turn the tool off for GSI |
| `obsdiag_tc: no .nc4 files in ...` | Check that the experiment's diags were copied to `obsall/<run>/` |
| `obsdiag_tc: more than one file for ...` | Make the `identconvid_filename` entry more specific |
| `obsdiag_comp: no ..._obsdiag.mat` | Run the per-TC stage for that TC with `identobsdiag=1` |
| `... was built from other experiments or obs types ...` | The namelist changed since that TC was run. Rerun the TC |

## Known limitations

- **Plot 7's ±20% color range** hasn't been checked against real denial runs yet.
- **Surface pressure ranges** in plots 4 and 5 are still provisional.
- **Composite plot 2 labels may touch with many TCs.** Each TC has one 14 pt label. This was tested with 2 TCs; labels may touch at around 30, and no warning prints.
- **The "Plot generated using GROOT" tag** can touch the axis labels. This happens across GROOT, not only in this tool.
- **Per-run plots show nothing for a type a run didn't assimilate.** Plots 4 and 5 make no figure; plots 3, 6 (ASM) and 8 (ASM) show N of 0. Use Matched to compare that run with the others.
