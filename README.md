# Thor

Thor is an offline SwiftUI training log for iPhone. **His** offers the original Push, Pull, and Legs rotation. **Hers** offers two glute-focused days, an upper-body day, core work, and cardio with a pink accent.

## Use Thor

1. Choose **His** or **Hers** in **Settings**. Thor saves the choice and opens the next day in that routine. Tap another day or swipe to change it. Tap **Start**, check off an exercise, or log your first set to begin. Each routine keeps its own unfinished session, timer, and history.
2. Tap the circle beside an exercise to log the remaining set goals together. If the load is new, choose it once and tap **Log sets**. Expand the exercise to log or adjust individual sets. Logging a set checks the exercise automatically. Unchecking undoes the sets added from the plan and keeps the sets you entered or edited. Dumbbell weights are per dumbbell. For bodyweight movements, use `0` or choose added weight.
3. Tap **End session**, then choose **Resume** or **Finish session** in the session header. Finishing saves the workout and advances the rotation. In **Settings → History**, you can find the last five sessions for each day of the selected routine. Open a workout and tap the trash icon to delete it. The app follows your iPhone’s Light or Dark appearance and Reduce Motion settings.

## Hers training plan

Train on three nonconsecutive days, such as Monday, Wednesday, and Friday. Use the first few workouts to find weights you can move with good form while leaving about two reps in reserve. The ranges below are targets for the first block. Thor suggests starting sets at the low end and updates the plan from logged work. [ACSM resistance training guidance](https://pmc.ncbi.nlm.nih.gov/articles/PMC12965823/)

| Day | Strength work | Cardio finisher |
| --- | --- | --- |
| Monday · Glutes | Hip thrust 3 × 8–12, Bulgarian split squat 2 × 8–12 per side, seated leg curl 2 × 10–15, hip abduction 2 × 12–20 | 10 min |
| Wednesday · Upper | Lat pulldown and seated cable row 3 × 8–12 each, incline dumbbell press 2 × 8–12, lateral raise 2 × 12–15, dumbbell curl and rope pushdown 2 × 10–15 each | 20 min |
| Friday · Lower | Romanian deadlift 3 × 8–12, leg press 3 × 10–15, dumbbell step-up 2 × 8–12 per side | 15 min |

Pick one core move per session. Do 2 × 8–12 dead bugs per side, 2 × 10–15 reverse crunches, or 2 × 8–12 Pallof presses per side. Core work trains trunk strength and stability. Waist measurements also depend on overall body composition and individual anatomy. [Abdominal exercise trial](https://pubmed.ncbi.nlm.nih.gov/21804427/)

For cardio, walk briskly or ride a bike at a pace where you can still talk. Tap the circle to log the suggested minutes, or expand the row to adjust the duration. These finishers are a starting point for building aerobic activity. [CDC guide to moderate intensity](https://www.cdc.gov/physical-activity-basics/adding-adults/what-counts.html)

### Progression

Thor starts with the programmed set count at the low end of the exercise’s rep range. Progression looks at the latest three completed sessions for each day. Within those sessions, Thor uses your typical set count, between two and four sets, and the weight you used most often in your last appearance for that exercise. Ties use the heavier load. Each set starts from its own logged reps at that weight. A full outing that meets the lower rep target adds one rep to a lowest-rep set. A short outing or a missed rep floor repeats the working targets, with new set slots starting conservatively.

Once all target sets reach the top of the range at the same working load in two of the eligible appearances, including the latest, Thor can suggest the next increment and reset the rep target to the bottom of the range. Increments are 1 kg per dumbbell, 2.5 kg for barbells, cables, and added bodyweight load, or 5 kg for machines. Thor keeps the current load when an increment would exceed 10% and can build up to two extra reps per set. Bodyweight-only goals progress through reps. Core suggestions use up to three appearances across the three-session windows for the selected routine. [ACSM load progression guidance](https://pubmed.ncbi.nlm.nih.gov/19204579/)

## Run in Device Hub

Requires a Mac with **Xcode 27 or later** selected in **Xcode → Settings → Locations → Command Line Tools**, and an iPhone simulator installed under **Xcode → Settings → Components**. The app deployment target is **iOS 18**.

```sh
bash scripts/run.sh
```

This builds, installs, and launches Thor in Device Hub. It reuses a booted iPhone simulator when available. Run with `THOR_DEVICE_ID=<simulator-uuid> bash scripts/run.sh` to pick a device. In VS Code, **⌘⇧B** runs the same command. You can also open `Thor.xcodeproj` directly in Xcode. Simulator builds require no signing or third-party dependencies.

Run the catalog, set logging, progression, retention, and persistence checks with `bash scripts/test.sh`.

## Install on your iPhone with TestFlight

1. Sign in under **Xcode → Settings → Accounts** with your Apple Developer account. In `Thor.xcodeproj`, open the **Thor** target's **Signing & Capabilities** and select your team. For local configuration, you can instead put `DEVELOPMENT_TEAM = YOUR_TEAM_ID` in a `Signing.local.xcconfig` file at the repo root.
2. Register an explicit App ID for the bundle identifier in `App.xcconfig`, which defaults to `com.jacobgothefors.thor`. Then create an iOS app record in App Store Connect with that identifier. [Register an App ID](https://developer.apple.com/help/account/identifiers/register-an-app-id) · [Add an app record](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/)
3. Run `bash scripts/testflight.sh` to archive and open it in Xcode Organizer, then select **Distribute App → App Store Connect** to upload. To archive and upload in one command, run `bash scripts/testflight.sh --upload`.
4. Once Apple processes the build, add it to an internal group under **App Store Connect → TestFlight**, add yourself as a tester, and install it in TestFlight on your iPhone.

Increase `CURRENT_PROJECT_VERSION` in `App.xcconfig` before uploading another build of the same version. TestFlight builds are available for up to 90 days. [Apple's TestFlight guide](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview/)
