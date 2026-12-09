# Supplementary material

This folder is the static website that accompanies the paper, and GitHub Pages serves it
from here:

**https://writingthroughtime.github.io/ancient-egyptian-rush-pens/**

There is no build step and nothing is computed in the browser. The page is one HTML file
plus pre-generated JSON and static figures. The styling and page boilerplate are carried
over from
[hieratic-complexity-and-sign-names](https://github.com/writingthroughtime/hieratic-complexity-and-sign-names).

```
docs/
  index.html            the whole page (vanilla JS, no dependencies beyond the fonts)
  data/
    sections.json       the list of figure cards: id, title, stat, figure, caption
  figures/              SVG or PNG figures referenced from sections.json
  .nojekyll             keeps GitHub Pages from running Jekyll on the folder
```

## Running it in your own fork

1. Make sure `docs/` is committed to `main`.
2. In your fork: **Settings → Pages**.
3. **Source:** *Deploy from a branch*. **Branch:** `main`, **Folder:** `/docs`. Save.

It will go live at `https://<your-user>.github.io/ancient-egyptian-rush-pens/`.

## Viewing it locally

`fetch()` needs HTTP, so opening `index.html` straight from disk will not load the data.
Serve the folder instead:

```
cd docs
python3 -m http.server 8000
```

## Adding a figure

Put the file in `figures/` and add an entry to `data/sections.json`. Interactive figures
(as in the previous site) can be added to `index.html` as further render functions once
the paper's figures are fixed.
