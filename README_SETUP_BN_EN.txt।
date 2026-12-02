# Global Sports Live — Firebase setup package

## Included
- `pubspec.yaml`: FlutterFire dependencies
- `lib/main.dart`: Black + Neon Green app, Firestore match feed, admin email/password login, admin match CRUD, video player
- `firestore.rules`: public match reads and admin-only writes
- `codemagic.yaml`: generates Android project, applies Google Services plugin, analyzes and builds APK

## Important
1. Keep `android/app/google-services.json` in the repository. Its Android package must be `com.globalsportslive.global_sports_live`.
2. Firebase Auth must have Email/Password enabled.
3. The Firestore document must be `admins/{YOUR_AUTH_UID}` with field `role` string `admin` (lowercase).
4. Publish `firestore.rules` in Firebase Console → Firestore Database → Rules. Do not leave the database in open test mode.
5. Add a user in Firebase Authentication → Users. The user's UID must match the admins document ID.
6. The in-app Admin button opens email/password login. Only the UID in the admins collection with role `admin` can manage matches.
7. Only enter stream URLs you own or are licensed to distribute. This app does not provide sports broadcast feeds.
8. This package does not upload files to GitHub or deploy Firebase Hosting automatically. Replace the repository files using GitHub's web editor/upload on your phone.
9. Cloud Storage is intentionally not used in this first pass. Image URLs can be entered in the admin editor. Check Firebase plan/billing requirements before enabling Storage.
