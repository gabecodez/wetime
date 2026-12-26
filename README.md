# WeTime promo site

This static landing page publishes from the root of the `website` branch to [GitHub Pages](https://gabecodez.github.io/wetime/). For a local preview, run `python -m http.server 8000 --bind 127.0.0.1` from this directory and open `http://localhost:8000/`.

The three product previews use WeTime’s Flutter demo screenshots. The fonts are used under the SIL Open Font License, with notices in `assets/`.

The web beta link falls back to the walkthrough after the preview channel expires. To point the site to a new beta, update the URL and expiration timestamp in `site.js`.

The header uses the [official GitHub logo](https://brand.github.com/foundations/logo). It refreshes the star count from GitHub's public repository API after page load. Keep the fallback count and its singular or plural label in `index.html` up to date for visitors without JavaScript or API access.

## Homepage video

The banner loops through three stock clips. The footage and stills are covered by the [Pexels License](https://www.pexels.com/license/), separate from the site's MIT license.

1. [Women Drinking Coffee](https://www.pexels.com/video/women-drinking-coffee-5701066/) by Sam Lion (2020), also used for the fallback stills
2. [People Playing Jenga](https://www.pexels.com/video/people-playing-jenga-8058258/) by Pavel Danilyuk (2021)
3. [Friends Having Fun in the Harbor Boardwalk](https://www.pexels.com/video/friends-having-fun-in-the-harbor-boardwalk-8774699/) by Kampus Production (2021)

The responsive WebP still loads first and stays visible if JavaScript or playback is unavailable. Once the page loads and the banner is visible, the browser requests one locally hosted MP4 based on the displayed width. Reduced motion, data saving and reported 3G or slower connections skip the download.

Each MP4 contains the full 13.85-second sequence, including the crossfade back to the café. Both sizes use a 27:25 crop, H.264 with fast start, 20 fps and no audio track. The browser loops the file while the banner is visible. Visitors can pause and resume playback.

## Android test

Share [the tester section](https://gabecodez.github.io/wetime/#android) with new volunteers. The email button opens a draft to WeTime’s existing support inbox. Add each requester to the closed track in Play Console and confirm access privately. The Play link is for accounts that already have access. See the [closed-test plan](https://github.com/gabecodez/wetime/blob/dev/play-store/closed-test.md) for the follow-up steps.
