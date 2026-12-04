# Segmentation research on real images

The maintained desktop app is an image-processing workbench. This page records a **separate, unmerged segmentation experiment**, not a feature or an accuracy claim for the desktop app.

## Question

Can an automatic no-reference selector choose a better mask than global Otsu thresholding on a frozen holdout? The hypothesis did not hold on either tested subset.

<img src="assets/segmentation-holdout.svg" alt="In both test subsets Otsu obtained higher mean IoU than the selector: 0.908 versus 0.770 and 0.597 versus 0.512." width="740">

| Subset | Frames | Selector mean IoU | Global Otsu mean IoU |
| --- | ---: | ---: | ---: |
| BBBC039 fluorescence | 20 | 0.770 | 0.908 |
| BBBC038 bright-background color | 12 | 0.512 | 0.597 |

IoU is the overlap between a predicted mask and the annotated foreground divided by their union. Higher is better for this metric. All 32 selections favored the Adaptive 0.50 option. Global Otsu had higher mean IoU on each subset, so this evidence does not support promoting the selector as the default.

## Reproduce the figure

Run `python scripts/render_research_evidence.py --check` from the repository root to verify that the committed figure matches the archived aggregates. To regenerate the SVG, run the same command without `--check`. Neither command reruns segmentation.

## What was tested

- MATLAB **R2025b Update 4**, Image Processing Toolbox 25.2, with an experimental benchmark patch on research base `6ba07d0710f8b548e198274698c7308bc53ff8f7`. The results do not belong to the maintained R2024a application CI.
- [BBBC039v1, Caicedo et al.](https://bbbc.broadinstitute.org/BBBC039): 20 held-out fluorescence frames after excluding the 12 previously scored, grouped by plate for the benchmark summary.
- [BBBC038v1](https://bbbc.broadinstitute.org/BBBC038): 12 qualifying bright-background color frames, averaged per frame. The subset used a predeclared dark-target polarity convention and quantized each frame to 8-bit intensity before thresholding.
- Subset selection and polarity handling were fixed before mask scoring. No results are pooled across subsets. The published collections may overlap, and the audit cannot establish acquisition independence. No negative controls or non-microscopy images were tested.
- The [aggregate data](research/segmentation-holdout.csv) and [chart generator](../scripts/render_research_evidence.py) reproduce the figure, not the original experiment. No dataset images, annotations, private paths or per-image records are included. Next evidence needed: independent acquisition groups, negative controls and representative non-microscopy images.
