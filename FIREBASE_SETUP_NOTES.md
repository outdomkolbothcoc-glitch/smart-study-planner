# Firebase Setup Notes

This project is now working with real Firebase on the iOS simulator.

## Important files

- `firestore.rules`
- `ios/Runner/GoogleService-Info.plist`
- `lib/firebase_options.dart`
- `ios/Runner/Runner.entitlements`
- `run_ios_simulator_tmp.sh`

## Firestore rules

The Firestore rules currently saved for this project are in:

- `firestore.rules`

These rules allow each signed-in user to read and write only their own data in:

- `tasks`
- `study_sessions`
- `notifications`

If Firestore starts showing `permission-denied` again, check that the same rules are still published in Firebase Console.

## iOS simulator

Use this command to run the app on the simulator:

```sh
./run_ios_simulator_tmp.sh
```

This script uses a clean temporary folder to avoid the macOS Desktop/Xcode extended-attributes build problem.

## Confirmed working flow

The following was tested successfully:

- log in
- open dashboard
- log out
- log back in
- add task
- edit task

## Firebase/iOS fixes that were needed

- iOS Firebase bundle ID was aligned with the app bundle ID
- `GoogleService-Info.plist` was normalized to the correct filename
- iOS keychain entitlement was fixed for Firebase Auth
- simulator helper scripts were updated to auto-pick an available iPhone simulator
