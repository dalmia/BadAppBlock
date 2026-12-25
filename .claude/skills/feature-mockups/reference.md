# feature-mockups: reference

## Folder shape (every feature)

```
design/mockups/<feature>/
  index.md            "Approved by <name> on YYYY-MM-DD" + list of flows and PNG links
  01-<flow>.html      standalone flow page (no scripts, offline)
  02-<flow>.html
  png/01-<Screen>.png one per screen, at 2x
  source/             canvas.json + *.dc.html (when made in Claude Design)
```

Name the feature folder in kebab-case and after the feature, not a date: `blocks`, `partner-invite`, `strict-mode`.

## Hand-written HTML (fallback) → PNG

Each screen is a `<figure class="screen" id="ScreenName">` with one child `.frame` at the artboard size.

```js
// node snap.mjs design/mockups/<feature>/01-<flow>.html
import { chromium } from 'playwright';
const file = process.argv[2];
const b = await chromium.launch();
const p = await b.newPage({ deviceScaleFactor: 2 });
await p.goto('file://' + new URL(file, 'file://' + process.cwd() + '/').pathname);
await p.evaluate(() => document.fonts.ready);
for (const fig of await p.locator('figure.screen').all()) {
  const id = await fig.getAttribute('id');
  await fig.locator('.frame').screenshot({ path: file.replace(/[^/]+\.html$/, `png/${file.match(/(\d\d)-/)[1]}-${id}.png`) });
}
await b.close();
```

Run it from a folder outside the repo with `npm install playwright && npx playwright install chromium`, so no `node_modules` lands in `design/`.
