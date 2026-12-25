# WeTime Google Play listing

See the [Android closed-test plan](closed-test.md) for tester recruitment, opt-in instructions and feedback prompts.

## Graphics

| Asset | File | Suggested alt text |
| --- | --- | --- |
| App icon, 512 × 512 | [app-icon.png](app-icon.png) | Rounded lime and peach W on a purple background. |
| Feature graphic, 1024 × 500 | [feature-graphic.png](feature-graphic.png) | WeTime graphic with the line “Make time for each other” and two availability cards. |
| Phone 1, 1188 × 2112 | [phone-01-today.png](phone-01-today.png) | The Today screen shows which friends are free for coffee or a walk. |
| Phone 2, 1188 × 2112 | [phone-02-share.png](phone-02-share.png) | The availability picker lets you choose an activity and share it for 30 minutes to four hours. |
| Phone 3, 1188 × 2112 | [phone-03-active.png](phone-03-active.png) | The Today screen shows an active availability status with time remaining. |
| Phone 4, 1188 × 2112 | [phone-04-friends.png](phone-04-friends.png) | The Friends screen shows an invite code, incoming request and accepted friends. |

The phone images use sample accounts in the Flutter demo. Refresh them with `flutter build web` followed by `node tools/capture-play.mjs`. The icon and feature graphic are reproducible with `python tools/render-brand.py` and Pillow.

## Listing copy

**App name**

WeTime

**Short description**

See who’s free to hang out and let your friends know when you are.

**Full description**

Make time for each other with WeTime. When you have a free hour or an open afternoon, let your friends know you’re up for hanging out. See who’s free for coffee, food, a walk, games or whatever sounds good.

- Share that you’re free for 30 minutes, one hour, two hours or four hours.
- See live availability from friends in your circle.
- Connect using invite codes and friend requests.
- Change or end your status whenever your plans change.

Share your invite code with someone you know and start making plans.

**Suggested category**

Social

## Play policy pages

Use the privacy, account-deletion, and community guidelines pages in [hosting](hosting).
Build the connected web app with `flutter build web --base-href=/account/ --output=build/play-hosting/account --dart-define-from-file=.local/firebase.json`.
Copy the three HTML pages into `build/play-hosting`. Deploy that directory to Firebase Hosting with clean URLs enabled.

The account-deletion page opens the Flutter sign-in and deletion flow under `/account/`.
The in-app Friends menu submits reports to Firestore under `safetyReports`. Only project operators can read those documents. The designated safety contact is responsible for reviewing reports in the Firebase console and applying the published community guidelines.
