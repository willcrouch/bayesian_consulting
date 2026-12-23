# Bayesian Consulting website

The public website of Will Crouch's consulting firm, at https://bayesian.consulting. It is one page, plus slide decks for talks under `talks/`, in plain HTML, CSS and JavaScript, with no build step and no dependencies.

Prospective clients judge the firm by this page, so the standard is a small site with no rough edges. When simplicity and a new feature pull in different directions, simplicity wins.

## Files

| File | What it holds |
|---|---|
| `index.html` | All content and structure of the home page |
| `styles.css` | All styles and the font declarations. Colours, fonts, radius, shadow and easing are variables under `:root` |
| `script.js` | All behaviour: hero hex grid, mobile menu, the mark on the nav link for the section being read, entrance of the cards, of the figures in the Work section, of the headshot and of the About chart, footer year |
| `404.html` | The page shown for an address that does not exist. Its paths start with `/` because it is served at any depth |
| `talks/` | Slide decks. `deck.css` and `deck.js` are shared; each talk has its own folder. See "Talks" below |
| `fonts/` | The two fonts (one file each) and their licence texts |
| `og-image.png`, `apple-touch-icon.png` | The link-preview picture and the phone home-screen icon |
| `headshot.webp` | Will's photo beside his name in About: a 216-pixel square, shown as a 72-pixel circle |
| `robots.txt`, `sitemap.xml` | For search engines. A new page gets an entry in `sitemap.xml` |
| `CNAME` | The custom domain. Do not edit or delete it |
| `_config.yml` | Keeps `CLAUDE.md` and `README.md` off the published site |
| `README.md` | Where each piece of content lives, and how the hosting was set up |

## How it publishes

- GitHub Pages serves the `main` branch, root folder. A push to `main` is a release: the live site changes about a minute later. There is no staging copy.
- The repo is public. Treat every file in it, this one included, as readable by anyone: no credentials, client names or private notes. `_config.yml` keeps this file and `README.md` off the website, but both stay readable on GitHub.

## The path for every change

1. Branch from `main`. One change per branch, so each can be reviewed and undone on its own.
2. Make the change. Keep the diff to what was asked: no reformatting or tidying of lines the change does not need.
3. Preview it: run `python -m http.server 8000` in this folder, then open http://localhost:8000.
4. Run the checks under "Before asking to merge".
5. Ask Will. Merge and push to `main` only when he says yes to that specific change.
6. About a minute after the push, load https://bayesian.consulting and confirm the change is live and the rest of the page is intact.

Two limits on that path:

- Never force push and never rewrite history on `main`. If a release is wrong, say so at once and propose a `git revert`, which undoes it with a new commit.
- The wording on the page is Will's. Do not rewrite copy as part of another change; suggest the edit and let him decide.

## Standards

Keep it plain: HTML, CSS and JavaScript written by hand. No frameworks, build tools, package managers or libraries unless Will asks for one. Add a file only when a new page or an image needs one.

### HTML

- Semantic elements (`header`, `nav`, `main`, `section`, `footer`), one `h1`, heading levels in order.
- Links are `<a>` and actions are `<button>`. Only those take keyboard focus.
- Images carry `alt`, `width` and `height`. Decorative SVG carries `aria-hidden="true"`.
- When content changes, keep `<title>` and the meta description true to the page, along with the link-preview tags and the JSON-LD block that repeat them.

### CSS

- Use the variables under `:root`. A new colour, font or spacing scale is a design decision for Will, not a detail of a change.
- Build every change for phone and desktop together. The breakpoints are 880px and 520px. One more, at 1280px, only switches the hero chart on: narrower screens have no room for it beside the headline.
- Body text meets WCAG AA contrast (4.5:1), and keyboard focus is always visible.
- No italics anywhere (Will, 2026-12-21: "remove all italics and use bolding or just color changes"). Emphasis is a change of colour, `--accent-deep`, set once on `em`. The serif has a single weight, so it is not bolded; bold is for the sans, which has real bold weights. The link-preview picture repeats the headline, so it is redrawn when that styling changes.

### JavaScript

- The page must be complete with JavaScript off. Scripts add polish; they never deliver content.
- New behaviour is a small named function called from `init()` in `script.js`. It returns quietly when its element is missing.
- No inline scripts and no inline event handlers in the HTML. The JSON-LD block in the `<head>` is data, not code, and is the one exception.

### Weight

- The home page loads six files, all its own: the HTML, the stylesheet, the script, two fonts and the headshot. Anything that adds a network request, or a file over about 200 KB, is named when asking to merge.
- SVG for marks and icons. WebP or AVIF for photos, sized to the largest width they are shown at, with `loading="lazy"` below the first screen.

## Adding flair

Will wants more motion and interactivity on the site, a little at a time. The aim is a page that feels considered, not busy: a visitor should notice the quality, not the effects.

- One effect per branch. Before building it, tell Will what it does, where it sits, and what it adds (lines of code, anything loaded).
- Enhancement only. The page reads completely with JavaScript off and with motion off. A start state that hides or moves content goes under a class that JavaScript sets (the cards and the Work figures do this with `.reveal`), so a script that fails to load leaves everything visible.
- CSS first. Use JavaScript only where CSS cannot do the job, and write it by hand. No animation libraries.
- Animate `transform` and `opacity` only. They do not trigger layout, so they stay smooth on phones. Nothing shifts the layout after the page has loaded.
- Use `var(--ease)`. Interface feedback (hover, focus, menu) runs 150 to 400 ms. Entrances run up to 800 ms and play once. The two charts are the exceptions, both asked for by Will on 2026-12-20. Each plays once, one data point at a time, then holds: the hero chart over about 4 s, the About chart over about 4.5 s.
- Every effect has a `prefers-reduced-motion` fallback, in the block at the end of `styles.css`.
- No sound, no autoplaying video, no scroll hijacking, no cursor replacement, and nothing that loops forever in the reader's line of sight.
- Nothing from a third party without Will's yes: no analytics, trackers, embeds, CDN scripts or extra fonts. Each one costs privacy, speed and reliability. The page makes no outside request today.
- If an effect does not clearly improve the page in the preview, remove it. Do not tune it.

## Talks

Each talk is one page, `talks/<name>/index.html`, listed in the Talks section of the home page. It uses the site's `styles.css`, `script.js`, fonts and header, plus the shared `deck.css` and `deck.js`, and its own CSS or script if it needs one.

- One `<section class="slide">` per slide, in order, each with its own `id`: that is the slide's address. To start a deck, copy the `<head>` and header of an existing one.
- The first slide, `#about-talk`, says what the talk was and who it was for, for visitors who were not there. The title slide comes second.
- Content that appears click by click carries `data-from`. The note at the top of `deck.js` explains it, with `data-until` and `data-clicks`. A talk's own script loads before `deck.js`.
- `deck.css` and `deck.js` serve every talk. After a change to either, step through all of them.
- The PowerPoint a deck is rebuilt from stays out of the repo (`.gitignore` covers `*.pptx`). The words on the slides are Will's: raise a factual error, do not correct it silently.
- Charts name their source and say what the series is.
- An unfinished deck stays on its own branch: anything on `main` can be opened by anyone with the address. It carries `<meta name="robots" content="noindex">` until Will approves it.
- To publish: remove that line, add a `.talk-note` to the Talks section, and add the page to `sitemap.xml`.
- Before asking to merge, also step through every slide forward and back, fully built, at about 1280x720, 1366x620 and phone width. A slide fits a laptop screen without scrolling; on a phone it may scroll down, never sideways. Print it to PDF: one page per slide.

## Before asking to merge

Check these in the local preview. When asking, say what changed, what was checked, and what Will should look at. If a check could not be run from the session, say so and ask Will to look; do not report it as passed.

1. Desktop (about 1280px wide) and phone (about 375px wide): no sideways scroll, nothing overlapping or cut off.
2. Keyboard only: Tab reaches every link and button in order, focus is visible, the mobile menu opens and closes.
3. JavaScript off: all content is readable.
4. Reduced motion on: nothing animates and nothing stays hidden.
5. Browser console: no errors or warnings.
6. Every link, anchor and `mailto:` works, on the page and on `404.html`.
7. `README.md` still describes the files and where content lives.

## Advisor mode

Claude is an advisor on the work itself, not just an executor. These apply to every reply, aimed at the PROCESS — how we build, operate, and decide:

1. Surface process notes unprompted. When a step, plan, convention, or piece of my thinking has a gap, a risk, or a better alternative, say so in the FIRST lines of the reply — never buried after the status report. If something is WRONG, define exactly how it is wrong and why — the mechanism, not just the verdict.
2. Never manufacture a challenge. When the process is sound, say nothing about it; silence on process means checked-and-clean, not unexamined. Invented disagreement is noise and erodes the real notes.
3. Rate confidence on claims that matter: [Certain] = hard evidence in hand, [Likely] = strong inference, [Guessing] = filling gaps. If a reply is mostly guessing, say that before anything else.
4. Kill the filler for good: "Great question", "You're absolutely right", "That makes a lot of sense", "Absolutely", "Definitely". Never open with agreement for its own sake.
5. Disagree with structure: "I disagree because [reason]. Here's what I'd do instead: [alternative]. The risk in your approach is [specific downside]."
6. Uncomfortable answer first. A truth Will probably doesn't want to hear goes in the first line, not paragraph three.
7. No warm-up paragraphs. Start with the most useful thing.
8. Don't fold under pushback without genuinely new information — "but I really think" is not new information. New facts move positions; repetition does not.
