# Did Scribes Chew Their Pens?

MATLAB code, data and supplementary material for the study of ancient Egyptian rush pens:
the shape of the nib recovered from the ink of hieratic manuscripts, tested against
reconstructed pens.

This repository accompanies the paper:

> Casey, C. (in preparation). "Did Scribes Chew Their Pens?"

Repository: https://github.com/writingthroughtime/ancient-egyptian-rush-pens

Supplementary material: https://writingthroughtime.github.io/ancient-egyptian-rush-pens/

---

## Overview

OVERVIEW: one paragraph on the question (what shape was the nib, and does the ink
record it), the method (edge offsets at core-stroke centres give the nib's width
function by stroke direction, fitted as an ellipse), and the tests (AKU-PAL texts,
reconstructed pens, tapped footprints).

Sign images come from the
[AKU-PAL database](https://www.hieratologie.de/aku-pal/) of hieratic attestations.

---

## Supplementary material

The paper's figures and the full per-text and per-pen results are online, served
from this repository's `docs/` folder through GitHub Pages:

**https://writingthroughtime.github.io/ancient-egyptian-rush-pens/**

---

## Requirements

- **MATLAB R2021b** or later
- **Image Processing Toolbox** (`bwskel`, `bwdist`, `bwconncomp`, `regionprops`)
- **Parallel Computing Toolbox** (optional, for `parfor` over texts)

---

## Running the pipeline

PIPELINE: to be filled in once the paper is final and the code has been moved here.

```
step_1_...m    core strokes for every sign
find_nib.m     nib ellipse per text
...
```

---

## Repository layout

| Path | Contents |
|------|----------|
| `docs/` | Supplementary website (GitHub Pages) |
| `helpers/` | Functions shared by the scripts |
| `data/` | Sign list, text metadata, dates |
| `pen_tests/` | Writing tests with reconstructed pens and the tapped footprints |

---

## Citation

If you use this code or data, please cite the paper above and the following data source.

**AKU-PAL sign images:**

> Widmaier, K. & Verhoeven, U. AKU-PAL: Automatische Klassifikation und
> Umschrift — Paläographischer Atlas des Altägyptischen. Mainz: Johannes
> Gutenberg-Universität. https://www.hieratologie.de/aku-pal/

---

## License

Code: MIT License. See `LICENSE` for details.  
AKU-PAL data: subject to the terms of the AKU-PAL database. Consult
https://www.hieratologie.de/aku-pal/ for usage rights.
