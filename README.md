# DhartiPutra – Android (Kotlin + Jetpack Compose)

Modern rebuild of `Dhartiputra_4.apk` (package `com.codeureka.jatjodi`).
compileSdk / targetSdk **36**, minSdk 26, Kotlin 2.2, Compose Material 3, edge-to-edge,
Photo Picker (no storage permission), HTTPS only.

## Build
1. Open this folder in **Android Studio** (latest stable). Let it sync (it creates the Gradle wrapper jar).
2. If prompted, accept *Tools > AGP Upgrade Assistant* to move to the newest plugin/library versions.
3. Run on a device, or *Build > Generate Signed App Bundle / APK* for release.

## Important
* **Signing key:** to install as an *update* over the old app, sign with the SAME keystore the old APK used.
  Otherwise users must uninstall the old app first.
* **HTTPS:** `jatjodi.com` must serve the API over HTTPS. Change URLs in `app/build.gradle.kts`
  (`API_BASE_URL`, `PROFILE_IMAGE_URL`) if needed.
* **Recovered, not documented, API.** Endpoints/fields were recovered from the old APK:
  `do_login`, `getMemberList`, `profile`, `save_member`, `update_member`, `changePassword` (all under `/Api/`).
  Items I could not confirm from the compiled code (adjust in `data/` if the server differs):
  - "Duty details / rank" is sent as `comment`.
  - Change password sends the new password as both `password` and `new_password`.
  - Date fields are sent as `yyyy-MM-dd`.
  - Search is done on-device (the old `searchMember` endpoint's parameter names weren't recoverable).

## Get an installable APK without installing Android Studio
Push this folder to a new GitHub repo (branch `main`). Actions ▸ "Build APK" ▸ Run workflow.
Download `app-debug.apk` from the run's Artifacts and install it on the phone
(allow "Install unknown apps"). A debug APK is signed with a debug key, so it will NOT update
the old app – uninstall the old one first. For Play Store/release use a proper keystore.
