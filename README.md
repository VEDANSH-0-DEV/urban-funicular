# Dhartiputra (Flutter: Android, iOS, Windows)

## 1. Backend (5 minutes)
1. Create a free project at supabase.com.
2. SQL editor: run `supabase/schema.sql`, then `supabase/002_notifications.sql`, then `003_social.sql`, then `004_push_voice.sql`, then `005_roles_events.sql`, then `006_open_signup.sql`, then `007_no_signin.sql` (no sign-in: people just enter a name), then `008_fix_permissions.sql` (fixes "permission denied for table" errors), then `009_blocks_and_account.sql` (blocking and delete-my-account), then `010_member_directory.sql` (gotra, birthday, mobile, WhatsApp, native place, work address), then `011_admin_and_privacy.sql` (in-app admin panel, private birthdays, edit/delete your own content), then `012_login_filters_reports.sql` (Google and email sign-in profiles, member reports).
3. Sign-in (Google and email):
   - Google Cloud Console > Credentials > Create OAuth client ID > Web application. Authorized redirect URI: `https://YOUR-PROJECT.supabase.co/auth/v1/callback`.
   - Supabase > Authentication > Sign In / Providers > Google: turn on and paste the client ID and secret.
   - Supabase > Authentication > URL Configuration > Redirect URLs: add `io.supabase.dhartiputra://login-callback/`.
   - Supabase > Authentication > Email Templates: put `{{ .Token }}` in both "Confirm sign up" and "Magic Link".
   - iOS only: add to ios/Runner/Info.plist `CFBundleURLTypes` with the scheme `io.supabase.dhartiputra`, and `FlutterDeepLinkingEnabled` set to false.
   - Google sign-in shows on Android and iOS. Windows uses the email code. "Allow anonymous sign-ins" can stay on for people who signed in the old way.
4. Copy Project URL and anon key (Settings > API).

## 2. App
```
flutter create --platforms=android,ios,windows .
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=your_anon_key
```
- Android release: add `<uses-permission android:name="android.permission.INTERNET"/>` to android/app/src/main/AndroidManifest.xml.
- iOS: add `NSPhotoLibraryUsageDescription` to ios/Runner/Info.plist. iOS builds need a Mac with Xcode.
- Windows builds need Windows 10/11 with Visual Studio (Desktop C++ workload).
- Open the app, type your name, tap Enter. The first person in becomes admin.

## Reels note
Reels use `video_player` (+ `video_player_win` on Windows). Videos must be under 50 MB (Supabase free plan limit) and 60 seconds.

## Phone push alerts (Android, iOS)
1. Create a Firebase project. Run `dart pub global activate flutterfire_cli`, then `flutterfire configure` in this folder.
2. iOS: in Firebase > Project settings > Cloud Messaging, upload an APNs key. In Xcode, enable Push Notifications and Background Modes > Remote notifications.
3. Firebase > Project settings > Service accounts > Generate new private key.
4. Deploy: `supabase functions deploy push` and `supabase secrets set FCM_SERVICE_ACCOUNT='<paste the JSON>'`.
5. Supabase dashboard > Database > Webhooks > create: table `notifications`, event INSERT, type Supabase Edge Function, function `push`.
Windows has no phone push; it shows alerts in the in-app bell.

## Voice rooms (all platforms)
1. Create a free LiveKit Cloud project (livekit.io). Copy its URL, API key and API secret.
2. `supabase functions deploy voice-token` and `supabase secrets set LIVEKIT_URL=wss://xxxx.livekit.cloud LIVEKIT_API_KEY=... LIVEKIT_API_SECRET=...`
3. Android: add `RECORD_AUDIO`, `MODIFY_AUDIO_SETTINGS`, `BLUETOOTH` and `BLUETOOTH_CONNECT` permissions to AndroidManifest.xml. iOS: add `NSMicrophoneUsageDescription` to Info.plist.
Each chat room has a headset button that opens its voice room.

## Roles, events, Explore
- Roles: member, moderator, admin. Make yourself admin with the SQL line in schema.sql; admins then make moderators in Profile > Admin tools > Members.
- Moderators can pin or delete posts and handle reports. Admins can also manage members and rooms.
- The Explore tab has events (with Going/Maybe), suggested members, trending posts, rooms and the full member list.

## Typing indicators
Uses Supabase Realtime Broadcast (on by default, no SQL needed). It shows "typing…" under the name in private chats and "Name is typing…" in rooms.

## If entering your name fails
1. Start the app with both `--dart-define` values (URL and anon key). If they are missing the app says so on screen.
2. Supabase > Authentication > Sign In / Providers: "Allow anonymous sign-ins" must be ON.
3. Run `supabase/007_no_signin.sql` in the SQL editor.
Note: with no email, the profile lives on that device. Clearing app data or uninstalling loses it.

If you see "permission denied for table ...": run `supabase/008_fix_permissions.sql`.

## Blocking, languages, account recovery, icon, store, clean-up
- **Blocking:** Members > ⋮ > Block, or Profile > Blocked members to undo. Blocked people vanish from your feed and chats, and can't message you.
- **Languages:** the translate button in the top bar switches English / हिन्दी. To add a language, add a map like `_hi` in main.dart and one line in the language menu.
- **No passwords, so no password reset.** Instead: Profile > Save my account (adds an email). On a new device use "Sign in with email" on the first screen. In Supabase > Authentication > Email Templates, add `{{ .Token }}` to the "Magic Link" and "Change Email Address" templates so the email shows the 6-digit code. Supabase's built-in email sender is limited to a few emails an hour; add your own SMTP (Authentication > SMTP Settings) for real use.
- **Icon and splash:** after `flutter create` run `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create`. The art is in `assets/` (swap in your own logo, same file names). `.github/workflows/main.yml` already does this.
- **Store pages:** see `store/listing.md` and `store/privacy-policy.md` (host the policy on a public page and paste its link in both stores).
- **Storage clean-up:** `supabase functions deploy cleanup --no-verify-jwt`, then `supabase secrets set CLEANUP_SECRET=pick-a-long-random-text`, then run the schedule lines at the bottom of `009_blocks_and_account.sql`. It deletes expired stories and any story/reel file no post points to. Photos from deleted posts are not covered yet.

## Members directory (from your original Android app)
- Tabs: Home, Reels, **Members**, Chat, Profile. Explore (events, suggestions) is the compass in the top bar.
- Members tab: search all fields or only Name / Gotra / City / Mobile, pull to refresh, Call button on each card.
- Tap a member for their full card: gotra, age, birthday, anniversary, mobile, WhatsApp (opens wa.me), native place, work address, with Call / WhatsApp / Message buttons.
- Edit your own card from Profile > Edit profile (all fields above, with date pickers and a progress bar).
- Mobile numbers and birthdays are visible to every member, like the original app. Don't add a number you want kept private.
- Logo: `assets/logo.png` (your sunrise-and-sprout art). Icon and splash are generated from the same art.

## Admin panel (Profile > Admin, or the ⋮ menu in the top bar)
Admins can run everything from the app, with no more trips to Supabase:
- **Overview:** live counts of members, posts, reels, stories, comments, events, messages and open reports.
- **Reports:** dismiss or delete reported posts.
- **Content:** browse and delete any post, reel, story, comment or event.
- **Members:** search; make or remove moderators and admins; suspend (read-only) or lift a suspension; remove someone for good.
- **Rooms:** create, rename, delete.
- **Announce:** write a banner everyone sees at the top of Home; switch it off or delete it.
- **Settings:** open or close new sign-ups, copy the member list as a spreadsheet, refresh ages.
Moderators get Reports, Content and Members (suspend only).

## For members
- Profile > Manage my posts, reels & stories: edit text and captions, delete anything you shared. You can also delete or edit your own reel from the reel itself (⋮).
- Birthdays are private. Other members only see an age.
- The phone app is locked to portrait; the Windows app resizes freely.
