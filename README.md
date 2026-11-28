# Dhartiputra (Flutter: Android, iOS, Windows)

## 1. Backend (5 minutes)
1. Create a free project at supabase.com.
2. SQL editor: run `supabase/schema.sql`, then `supabase/002_notifications.sql`, then `003_social.sql`, then `004_push_voice.sql`, then `005_roles_events.sql`, then `006_open_signup.sql` (removes invite codes: sign-up is open).
3. Authentication > Providers > Email: turn OFF "Confirm email" (or confirm by mail each time).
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
- Sign up inside the app with your name, email and password. The first account becomes admin automatically (after you run `supabase/006_open_signup.sql`).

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

## If you can't log in
1. The app must be started with both `--dart-define` values (URL and anon key). If they are missing the app now says so on screen.
2. Supabase > Authentication > Sign In / Providers > Email: turn OFF "Confirm email" while testing, otherwise you must click the email link first.
3. Passwords need at least 6 characters.
4. Run `supabase/006_open_signup.sql` so every account gets a profile automatically.
