# Thor

Thor is an offline SwiftUI training log for iPhone. Swipe between Push, Pull, and Legs. Each day has ten exercises to choose from and the same four core exercises at the bottom.

## Use Thor

1. Thor opens the day after your last completed session in the Push → Pull → Legs rotation. Tap another day or swipe to change it. Tap **Start**, check off an exercise, or log your first set to begin. The header shows the session's weekday, training day, and elapsed time. Reopening an unfinished session resumes its timer.
2. Tap the circle beside an exercise to log the remaining set goals together. If the load is new, choose it once and tap **Log sets**. Expand the exercise to log or adjust individual sets. Logging a set checks the exercise automatically. Unchecking undoes the sets added from the plan and keeps the sets you entered or edited. Dumbbell weights are per dumbbell. For bodyweight movements, use `0` or choose added weight.
3. Tap **End session**, then choose **Resume** or **Finish session** in the session header. Finishing saves the workout and advances the rotation. Thor keeps the latest five sessions for each day. To delete one, open it in **History**, tap the trash icon, and confirm. The app follows your iPhone’s Light or Dark appearance and Reduce Motion settings.

### Progression

Thor starts with three sets at the low end of the exercise’s rep range. Progression looks at the latest three completed sessions for each day. Within those sessions, Thor uses your typical set count, between two and four sets, and the weight you used most often in your last appearance for that exercise. Ties use the heavier load. Each set starts from its own logged reps at that weight. A full outing that meets the lower rep target adds one rep to a lowest-rep set. A short outing or a missed rep floor repeats the working targets, with new set slots starting conservatively.

Once all target sets reach the top of the range at the same working load in two of the eligible appearances, including the latest, Thor can suggest the next increment and reset the rep target to the bottom of the range. Increments are 1 kg per dumbbell, 2.5 kg for barbells, cables, and added bodyweight load, or 5 kg for machines. Thor keeps the current load when an increment would exceed 10% and can build up to two extra reps per set. Bodyweight-only goals progress through reps. Core suggestions use up to three appearances from the same three-session windows across Push, Pull, and Legs. [ACSM load progression guidance](https://pubmed.ncbi.nlm.nih.gov/19204579/)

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
