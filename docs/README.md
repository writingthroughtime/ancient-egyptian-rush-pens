# Supplementary material

This folder is the static website that accompanies the paper, served by GitHub Pages:

**https://writingthroughtime.github.io/ancient-egyptian-rush-pens/**

There is no build step. The page is one HTML file (vanilla JavaScript, no libraries) plus
JSON written by `compare_pens_akupal.m` and static SVG figures. The only computation in the
browser is the projection of the 3-D scatter. The styling is carried over from
[hieratic-complexity-and-sign-names](https://github.com/writingthroughtime/hieratic-complexity-and-sign-names).

```
docs/
  index.html             the whole page
  data/
    features.json        texts and pens with their three features, similarities and the
                         test statistics; written by compare_pens_akupal.m (saveSiteData)
    pens.json            name and description of each pen, shown when a pen is clicked
                         (edit by hand; an optional "image" field names a file in figures/)
    gallery.json         the gallery photos in order: [{file, caption}]
    sections.json        the cards: id, part, title, stat, figure (one file in figures/),
                         images (a list of {file, caption} shown as a gallery), caption (HTML),
                         background (optional CSS colour behind the images, images are
                         otherwise shown as they are, transparency included).
                         part is "pen-tests", "water-absorption", "ptahhotep" or
                         "nib-finder" and decides
                         which section of the page the card goes in
  figures/               SVG figures written by compare_pens_akupal.m (saveFigures)
    experiments/         photographs of the experiments, referenced from sections.json
    gallery/             the photo gallery (carousel at the bottom of the page)
  make_gallery_json.py   writes data/gallery.json from figures/gallery/: new photos get their
                         file name as the caption, captions already written are kept,
                         deleted photos are dropped. Run it after changing the folder.
  add_gallery.py         one-time patch that put the gallery into index.html (done)
  .nojekyll              keeps GitHub Pages from running Jekyll on the folder
```

## What the page shows

The page has two parts. **Experiments**, with the subsections **Ptahhotep test line**,
**Pen Tests** and **Water Absorption**, holds photograph galleries from `sections.json` (file names under
`figures/experiments/`, a card whose file is missing says so). **Nib Finder results** holds:

1. **Nib footprints of ancient texts and modern pens**: the three features (angle
   uncertainty, aspect, width dispersion) as a rotatable 3-D scatter, the interactive
   version of figure 2 of `compare_pens_akupal.m`. Drag to rotate, or leave it turning.
   Each dot is one AKU-PAL text, coloured by date; clicking it opens the text's page on
   AKU-PAL. Each triangle is one test pen; clicking it opens a card with the pen's
   description from `data/pens.json` and its features.
2. **Results**: the result sentence with the test statistics, and the per-pen table
   (features, median similarity, texts it is nearest to). Clicking a row opens the pen card.
3. **Figure cards** with `"part": "nib-finder"` from `data/sections.json`. A card whose
   figure file does not exist yet says so instead of showing a broken image.

## Updating it

Run `compare_pens_akupal.m` with `saveFigures = true` and `saveSiteData = true`. That
rewrites `data/features.json` and the figures. Pen descriptions (`data/pens.json`) and the
figure cards (`data/sections.json`) are edited by hand.

## Viewing it locally

`fetch()` needs HTTP, so opening `index.html` straight from disk will not load the data.
Serve the folder instead:

```
cd docs
python3 -m http.server 8000
```

and open http://localhost:8000/.

## Running it in your own fork

1. Make sure `docs/` is committed to `main`.
2. In your fork: **Settings → Pages**.
3. **Source:** *Deploy from a branch*. **Branch:** `main`, **Folder:** `/docs`. Save.

It will go live at `https://<your-user>.github.io/ancient-egyptian-rush-pens/`.
