# WeTime promo site

This static landing page publishes from the root of the `website` branch to [GitHub Pages](https://gabecodez.github.io/wetime/). For a local preview, run `python -m http.server 8000 --bind 127.0.0.1` from this directory and open `http://localhost:8000/`.

The hero uses optimized WebP files in `assets/friends-cafe.webp` and `assets/friends-cafe-640.webp`. The three product previews use WeTime’s Flutter demo screenshots. The fonts are used under the SIL Open Font License, with notices in `assets/`.

The web beta link falls back to the walkthrough after the preview channel expires. To point the site to a new beta, update the URL and expiration timestamp in `site.js`.

## Photo provenance

The café photo was created with the built-in ImageGen tool using this prompt:

```text
Use case: photorealistic-natural.
Asset type: WeTime social app landing page photo, near-square editorial composition.
Primary request: A candid photo of three adult friends laughing together outside a neighborhood café on an unplanned late-afternoon hangout. Natural and warmly observed, like a frame from an independent magazine's photo essay.
Scene and subjects: A Black man in his late twenties in a relaxed moss-green overshirt laughs on the left, an East Asian woman in a pale lilac shirt with a dark fringed bob smiles in the middle, and a curly-haired woman in an oatmeal jacket looks at them from the right. They are seated close together on a sunny café terrace at a single small table, with cups and a folded newspaper. Patio and a charcoal storefront behind them, with subtle city greenery and a little brick. No legible text.
Framing: Waist-up, keep all three faces comfortably centered, no cropped heads, casual angled point of view at their eye level. The composition must also work cropped slightly at the bottom where a website badge will sit. Natural differences in their poses, expressions, and hairstyles rather than posed stock photography.
Medium: High-end documentary 35mm film photo, subtle fine grain, gently warm tones, rich shadows, natural skin textures. Low warm sun and natural fill, calm greens, lilac accent, cream and olive, no strong filters. No phone in the foreground, no lettering, no title, no logos, no watermark. Square composition.
```

## Android test

Share [the tester section](https://gabecodez.github.io/wetime/#android) with new volunteers. The email button opens a draft to WeTime’s existing support inbox. Add each requester to the closed track in Play Console and confirm access privately. The Play link is for accounts that already have access. See the [closed-test plan](https://github.com/gabecodez/wetime/blob/dev/play-store/closed-test.md) for the follow-up steps.
