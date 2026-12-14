# Did Scribes Chew Their Pens?

MATLAB code, data and supplementary material for a study of the ancient Egyptian rush pen:
Nib Finder recovers the footprint of the pen nib from the ink of hieratic manuscripts, and the
footprints of 292 AKU-PAL texts are compared with those of eight reconstructed pens, four cut
to a nib and four chewed into brushes.

This repository accompanies the paper:

> Casey, C., Belot, M. & Sober, B. (in preparation). "Did Scribes Chew Their Pens? Searching
> for the Real Pens behind Ancient Egyptian Manuscripts."

Repository: https://github.com/writingthroughtime/ancient-egyptian-rush-pens

Supplementary material (interactive figure, results table, figures):
https://writingthroughtime.github.io/ancient-egyptian-rush-pens/

---

## What is here

**Nib Finder** (`nib_finder/`) takes an image of writing and returns the footprint of the nib
that wrote it. Edge offsets measured at the centres of core strokes give the half-width of
the stroke as a function of direction, and an ellipse fitted to that function is the nib
footprint. Each image yields, among other values:

| Feature | Meaning |
|---|---|
| `aspect` | minor over major axis of the fitted ellipse (b/a), how flat the nib is |
| `widthDispersion` | within each 5° direction bin, the interquartile range of the stroke half-width divided by its median, averaged over bins by point count: how much the stroke width wanders within a direction |
| `alphaCi95Deg` | angle uncertainty: 95 % confidence half-width of the nib angle, from a bootstrap of the edge-offset cloud (`alphaCiBootstrap.m`): how well the pen held its angle |
| `alphaDeg` | the nib angle itself (not used in the comparison: it depends on how the pen was held) |

**Footprint similarity** (`nib_finder/footprintSimilarity.m`) between two footprints is
exp(−d²/2), where d is the Euclidean distance over the three features aspect, width
dispersion and angle uncertainty, each standardised by its standard deviation across the
AKU-PAL texts. 1 is an identical footprint, 0.61 is one standard deviation off in a single
feature.

**The comparison** (`compare_pens_akupal.m`) runs Nib Finder on the writing tests of the
eight pens, scores every pen against every text, and tests whether the cut nibs (pens 1, 2,
7, 8) or the chewed brushes (pens 3 to 6) fit the texts better. The texts' features come
from Nib Finder run on the AKU-PAL sign images, which are not redistributed here, so the
per-text results are shipped as csv files in `data/`.

---

## Requirements

- MATLAB R2021b or later (tested on R2024b)
- Image Processing Toolbox (`bwskel`, `bwdist`, `bwconncomp`, `regionprops`)
- Statistics and Machine Learning Toolbox (`signrank`, `bootci`, `binocdf`, `prctile`)
- Parallel Computing Toolbox (optional: `parfor` over the pen images, otherwise the loops run serially)

No other dependencies. `violinplot` (R2024b and later) is used when present, with
`boxchart` as the fallback.

---

## Running it

From the repository root in MATLAB:

```
find_pen_nibs          % run this first: Nib Finder on the eight test pens (a few minutes)
compare_pens_akupal    % the comparison, the figures, the numbers in the paper
```

`find_pen_nibs.m` writes one result file per pen image into `pen_tests/pen_results/`
(`*.mat`, not committed) and `results/pen_nibs.csv`. It is resumable: images that already
have a result file are skipped, so delete a result file to redo that pen.
`compare_pens_akupal.m` calls the same procedure itself, so running it alone is enough on a
fresh clone.

`compare_pens_akupal.m` writes:

| Output | Contents |
|---|---|
| `results/pen_akupal_similarity.csv` | one row per text: features, similarity to every pen, nearest pen |
| `results/pen_nibs.csv` | one row per pen: the features from Nib Finder |
| `results/results_table.csv` | one row per pen: features, median similarity, texts it is nearest to (the table in the paper) |
| `docs/figures/*.svg` | the figures (`saveFigures = true`) |
| `docs/data/features.json` | the data behind the website's interactive figure (`saveSiteData = true`) |

The command window prints the results table and a block headed "Numbers for the paper":
sample sizes, the scales, the per-category medians, the paired test (Wilcoxon signed rank
and the exact sign test) and a result sentence with the numbers filled in.

Run control at the top of each script sets the writing test used (test 2, the directed
stroke test), the text filter (at least 20 fitted signs), the number of workers, and whether
figures and site data are written.

---

## Repository layout

| Path | Contents |
|---|---|
| `compare_pens_akupal.m` | the comparison script (entry point) |
| `find_pen_nibs.m` | Nib Finder on the test pens (run first, or let the comparison do it) |
| `nib_finder/` | Nib Finder: `nibFromFacsimileImage.m` (one image in, one footprint out), `fitNibEllipse.m`, the footprint and offset functions, `findPenNibs.m` (the pen procedure and the pen categories), `alphaCiBootstrap.m`, `footprintSimilarity.m`, `iris.m` (colormap) |
| `helpers/` | core-stroke extraction used by Nib Finder (`findCoreStrokes.m` and its dependencies) |
| `pen_tests/modern/` | the directed stroke test (test 2) of pens 1 to 8, scanned at 600 dpi |
| `pen_tests/pen_results/` | Nib Finder result files for the pens (generated, not committed) |
| `data/nib_summary.csv` | Nib Finder on the AKU-PAL texts, one row per text (aspect, angle, counts, dates) |
| `data/text_width_dispersion.csv` | width dispersion of every text, from its edge-point cloud |
| `data/text_angle_uncertainty.csv` | angle uncertainty of every text, from its edge-point cloud |
| `data/texts.csv` | AKU-PAL text metadata and page URLs |
| `results/` | outputs of the comparison (committed, so the results can be read without running MATLAB) |
| `docs/` | the supplementary website (GitHub Pages), see `docs/README.md` |

The per-text edge-point clouds (`nib_points/points_*.mat`) that `data/text_width_dispersion.csv`
and `data/text_angle_uncertainty.csv` were computed from are too large for the repository.
The code that computes them from the clouds is in `compare_pens_akupal.m` and runs when a
cache file is missing and the clouds are present in `nib_points/`.

---

## The pens

| Pen | Nib | Chewing | Category |
|---|---|---|---|
| 1 | round (cut once) | unchewed | cut nib |
| 2 | chisel (cut twice) | unchewed | cut nib |
| 3 | round (cut once) | chewed after cutting | chewed brush |
| 4 | chisel (cut twice) | chewed after cutting | chewed brush |
| 5 | round (cut once) | chewed before cutting | chewed brush |
| 6 | chisel (cut twice) | chewed before cutting | chewed brush |
| 7 | shell pen (tongue of shell trimmed square) | unchewed | cut nib |
| 8 | pith pen (shell peeled back, pith cut to a chisel) | unchewed | cut nib |

The categories are set in `nib_finder/findPenNibs.m` (`chewedPens`). Pen descriptions shown
on the website are in `docs/data/pens.json`.

---

## Citation

If you use this code or data, please cite the paper above and the data source:

> AKU-PAL: CITATION_AKU_PAL (use the citation form reviewed by the AKU team).
> https://aku-pal.uni-mainz.de/

## License

See `LICENSE`.
