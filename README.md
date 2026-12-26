# WeTime promo site

This static landing page publishes from the root of the `website` branch to [GitHub Pages](https://gabecodez.github.io/wetime/). For a local preview, run `python -m http.server 8000 --bind 127.0.0.1` from this directory and open `http://localhost:8000/`.

The three product previews use WeTime’s Flutter demo screenshots. The fonts are used under the SIL Open Font License, with notices in `assets/`.

The web beta link falls back to the walkthrough after the preview channel expires. To point the site to a new beta, update the URL and expiration timestamp in `site.js`.

The header uses the [official GitHub logo](https://brand.github.com/foundations/logo). It refreshes the star count from GitHub's public repository API after page load. Keep the fallback count and its singular or plural label in `index.html` up to date for visitors without JavaScript or API access.

## Homepage video

The banner uses [Women Drinking Coffee by Sam Lion](https://www.pexels.com/video/women-drinking-coffee-5701066/) (2020). The footage and stills are covered by the [Pexels License](https://www.pexels.com/license/), separate from the site's MIT license.

The responsive WebP still loads first and stays visible if JavaScript or playback is unavailable. Once the page loads and the banner is visible, the browser requests one locally hosted MP4 based on the displayed width. Reduced motion, data saving and reported 3G or slower connections skip the download.

Both MP4s are cropped to 27:25 and encoded as H.264 with fast start, 20 fps and no audio track. The 10.2-second clip pauses offscreen and ends on a still frame. Visitors can pause, resume or replay it.

## Android test

Share [the tester section](https://gabecodez.github.io/wetime/#android) with new volunteers. The email button opens a draft to WeTime’s existing support inbox. Add each requester to the closed track in Play Console and confirm access privately. The Play link is for accounts that already have access. See the [closed-test plan](https://github.com/gabecodez/wetime/blob/dev/play-store/closed-test.md) for the follow-up steps.
