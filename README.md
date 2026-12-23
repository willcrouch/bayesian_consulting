# Bayesian Consulting — Website

Static one-page site for Bayesian Consulting LLC. Plain HTML / CSS / JS — no build step.

## Files

```
index.html             # page structure & content
styles.css             # all styles, and the font declarations
script.js              # hex grid, mobile nav, nav mark for the section being read, entrances
404.html               # shown for an address that does not exist
fonts/                 # the two fonts (one file each) and their licences
og-image.png           # picture shown when the address is shared (1200 x 630)
apple-touch-icon.png   # icon shown when the site is saved to a phone's home screen
headshot.webp          # Will's photo beside his name in About (216 x 216, shown as a circle)
talks/                 # slide decks: deck.css and deck.js are shared, each talk has its own folder
robots.txt             # tells search engines they may index the site
sitemap.xml            # lists the site's pages for search engines
CNAME                  # the custom domain; do not edit or delete
_config.yml            # keeps CLAUDE.md and README.md off the published site
CLAUDE.md              # working rules for changes made with Claude
README.md              # this file
```

## Run locally

Open `index.html` in a browser. That's it.

If you want a local server (recommended so relative paths behave like production):

```bash
# Python 3
python3 -m http.server 8000

# or Node
npx serve .
```

Then visit http://localhost:8000.

## Deploy with GitHub Pages

1. Create a repo (e.g. `bayesian-consulting-site`) and push the files above to `main`.
2. In the repo → **Settings** → **Pages**.
3. Under **Build and deployment**, set **Source** to `Deploy from a branch`.
4. Pick branch `main`, folder `/ (root)`. Save.
5. After a minute, your site is at `https://<your-username>.github.io/<repo-name>/`.

### Using your custom domain (bayesian.consulting)

1. In **Settings → Pages → Custom domain**, enter `bayesian.consulting` (or `www.bayesian.consulting`).
2. At your DNS provider, add either:
   - **Apex** (`bayesian.consulting`): four A records pointing to GitHub's IPs
     `185.199.108.153`, `185.199.109.153`, `185.199.110.153`, `185.199.111.153`
   - **Subdomain** (`www.bayesian.consulting`): a CNAME pointing to `<your-username>.github.io`
3. Wait for DNS to propagate, then enable **Enforce HTTPS** in the same Pages settings panel.

GitHub will create a `CNAME` file in the repo automatically when you save the custom domain — don't delete it.

## Editing content

Almost everything you'll want to change is in `index.html`:

- **Service cards**: search for `<article class="card"` — there are four.
- **Current work and talks**: the `<section id="work">` block. Its four cards describe a live engagement, so they need updating as it moves on. The `<section id="talks">` block after it lists the talks: a `.talk-note` for each, linking to its slides.
- **Slides for a talk**: `talks/<name>/index.html`. Each `<section class="slide">` is one slide, in order; the first says what the talk was and who it was for. Arrow keys, Page Up/Down (a presenter's clicker), Home and End move through them. The slide numbers in the table of contents are typed in, so check them when slides move. Content that appears click by click carries `data-from`; the note at the top of `talks/deck.js` explains it.
- **PowerPoint files**: `.gitignore` keeps every `*.pptx` out of this public repo. The decks under `talks/` were rebuilt from them and do not need them.
- **Figures above the Work cards**: the `<figure class="settle">` block. The five numbers are examples for the picture, not client data; the caption says so.
- **Hero chart**: the `<svg class="hero-chart">` block near the top. It is a drawing with no text to edit, and it shows only on screens 1280px wide and up.
- **About blurb**: the `<section id="about">` block.
- **Headshot**: `headshot.webp`, shown as a circle beside the name in About. To change it, replace the file with another square WebP of the same name, about 216 pixels wide. The full-size photo it was cut from stays out of the repo (see `.gitignore`).
- **About chart**: the `<svg class="fit-chart">` block above the facts box. Its twelve points are examples from a random generator, not client data. The line and the band are computed from those points, so they cannot be edited by hand: changing a point means recomputing both.
- **LinkedIn address** appears in three places: the About facts box, the line under the contact email, and the business-facts block in the `<head>`.
- **Contact email** appears in three places: the contact link, the footer link, and the business-facts block in the `<head>`. Each link carries it twice, as the text shown and as the `mailto:` target. Find/replace if it ever changes.
- **Page title and description** appear twice in the `<head>`: once for search engines (`<title>`, `description`) and once for link previews (`og:title`, `og:description`). Change both together.
- **Share image**: `og-image.png` shows the headline. If the headline changes, the image needs redrawing.
- **Emphasized words**: the blue words in the headings, the wordmark, and the footer line are wrapped in `<em>`. They show in the accent color and upright; the site uses no italics.

The color palette and type sizes live at the top of `styles.css` under `:root` — change values there to retheme the whole site.

The fonts are served from `fonts/`, not from Google. The files hold Latin characters only. To change a font, replace its file and its `@font-face` block at the top of `styles.css`, and keep its licence text beside it.

## Browser support

Modern evergreen browsers (Chrome, Edge, Firefox, Safari). The hexagon grid is SVG drawn by `script.js`, and the entrances and the nav mark use `IntersectionObserver`; both have been ubiquitous since ~2018. With JavaScript off the page shows all of its content, without the grid, the entrances and the nav mark.
