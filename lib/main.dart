import 'dart:async';
import 'dart:io' show Platform;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import 'package:video_player/video_player.dart';

typedef M = Map<String, dynamic>;
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
const _redirect = 'io.supabase.dhartiputra://login-callback/';
SupabaseClient get db => Supabase.instance.client;
final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
Map<String, M> people = {};
Set<String> blocked = {};
final lang = ValueNotifier<String>('en');
const _hi = {
  'Home': 'होम', 'Reels': 'रील्स', 'Explore': 'खोजें', 'Chat': 'चैट', 'Profile': 'प्रोफ़ाइल', 'Language': 'भाषा',
  'Notifications': 'सूचनाएँ', 'Post': 'पोस्ट करें', 'What’s on your mind': 'आपके मन में क्या है',
  'Edit profile': 'प्रोफ़ाइल बदलें', 'Sign out': 'साइन आउट', 'Blocked members': 'ब्लॉक किए गए सदस्य', 'Unblock': 'अनब्लॉक करें',
  'Sons and daughters of the soil, together.': 'धरती के बेटे-बेटियाँ, एक साथ।',
  'No email or password needed. Just tell us your name.': 'ईमेल या पासवर्ड की ज़रूरत नहीं। बस अपना नाम बताइए।',
  'Your name': 'आपका नाम', 'Enter Dhartiputra': 'धरतीपुत्र में प्रवेश करें', 'Entering…': 'प्रवेश हो रहा है…',
  'Already saved your account? Sign in with email': 'खाता पहले से सहेजा है? ईमेल से साइन इन करें',
  'Comments': 'टिप्पणियाँ', 'Upcoming events': 'आने वाले कार्यक्रम', 'New event': 'नया कार्यक्रम',
  'Suggested for you': 'आपके लिए सुझाव', 'Trending this week': 'इस हफ़्ते चर्चा में', 'Rooms': 'कमरे',
  'Members': 'सदस्य', 'Going': 'आऊँगा', 'Maybe': 'शायद', 'Save my account': 'मेरा खाता सहेजें', 'Delete my account': 'मेरा खाता हटाएँ',
  'Sign in to join your community.': 'अपने समुदाय से जुड़ने के लिए साइन इन करें।', 'Continue with Google': 'Google से जारी रखें', 'Opening Google…': 'Google खुल रहा है…',
  'or': 'या', 'Email address': 'ईमेल पता', 'Send code': 'कोड भेजें', 'Confirm code': 'कोड की पुष्टि करें', 'Change email': 'ईमेल बदलें',
  'Resend code': 'कोड दोबारा भेजें', 'Please wait…': 'कृपया प्रतीक्षा करें…', '6-digit code': '6 अंकों का कोड',
  'Filters': 'फ़िल्टर', 'Sort': 'क्रमबद्ध करें', 'Reset': 'रीसेट', 'Clear filters': 'फ़िल्टर हटाएँ', 'Report': 'रिपोर्ट करें', 'Block': 'ब्लॉक करें', 'Send report': 'रिपोर्ट भेजें',
};
String tr(String k) => lang.value == 'hi' ? (_hi[k] ?? k) : k;
Future<void> setLang(String v) async {
  lang.value = v;
  (await SharedPreferences.getInstance()).setString('lang', v);
}
Future<void> setBlock(BuildContext c, String id, bool on) async {
  try {
    if (on) {
      await db.from('blocks').insert({'blocked': id});
      blocked.add(id);
    } else {
      await db.from('blocks').delete().eq('blocked', id);
      blocked.remove(id);
    }
    if (c.mounted) toast(c, on ? 'Blocked.' : 'Unblocked.');
  } catch (e) {
    if (c.mounted) toast(c, errText(e));
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid || Platform.isIOS) await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  if (_url.isEmpty || _key.isEmpty) {
    runApp(const MaterialApp(home: Scaffold(body: Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Supabase isn’t connected yet. Start the app with --dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=... (see README).', textAlign: TextAlign.center))))));
    return;
  }
  await Supabase.initialize(url: _url, anonKey: _key);
  lang.value = (await SharedPreferences.getInstance()).getString('lang') ?? 'en';
  runApp(const DhartiputraApp());
}

String nameOf(dynamic id) => (people[id]?['name'] ?? 'Member').toString();
String ago(String iso) {
  final d = DateTime.now().difference(DateTime.parse(iso).toLocal());
  if (d.inMinutes < 1) return 'now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  return '${d.inDays}d';
}
void toast(BuildContext c, String m) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(m)));
String errText(Object e) => e is String ? e : e is PostgrestException ? e.message : e is AuthException ? e.message : 'Something went wrong. Check your connection and try again.';
Widget narrow(Widget w, [double max = 680]) => SafeArea(top: false, child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: w)));

const softBorder = OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(14)), borderSide: BorderSide.none);
const sunrise = LinearGradient(colors: [Color(0xFFE02D22), Color(0xFFFF8A1F)], begin: Alignment.topLeft, end: Alignment.bottomRight);
TextStyle display(double size, {Color? color, FontWeight w = FontWeight.w800}) => GoogleFonts.getFont('Bricolage Grotesque', fontSize: size, fontWeight: w, color: color);

ThemeData _theme(Brightness b) {
  final dark = b == Brightness.dark;
  final red = dark ? const Color(0xFFFF6B4A) : const Color(0xFFD62B1F);
  final cs = ColorScheme.fromSeed(seedColor: const Color(0xFFD62B1F), brightness: b).copyWith(
    primary: red,
    onPrimary: dark ? const Color(0xFF2A0A04) : Colors.white,
    secondary: dark ? const Color(0xFFFFA94D) : const Color(0xFFF97316),
    surface: dark ? const Color(0xFF211916) : Colors.white,
  );
  final base = GoogleFonts.figtreeTextTheme(ThemeData(brightness: b).textTheme);
  TextStyle? disp(TextStyle? t, double size) => GoogleFonts.getFont('Bricolage Grotesque', textStyle: t, fontSize: size, fontWeight: FontWeight.w800, height: 1.15);
  TextStyle? sans(TextStyle? t, double size, FontWeight w, double h) => t?.copyWith(fontSize: size, fontWeight: w, height: h);
  final text = base.copyWith(
    headlineMedium: disp(base.headlineMedium, 28),
    headlineSmall: disp(base.headlineSmall, 22),
    titleLarge: disp(base.titleLarge, 20),
    titleMedium: sans(base.titleMedium, 16, FontWeight.w700, 1.35),
    titleSmall: sans(base.titleSmall, 14, FontWeight.w700, 1.35),
    bodyLarge: sans(base.bodyLarge, 16, FontWeight.w400, 1.45),
    bodyMedium: sans(base.bodyMedium, 14, FontWeight.w400, 1.45),
    bodySmall: sans(base.bodySmall, 12, FontWeight.w400, 1.35),
    labelLarge: sans(base.labelLarge, 14, FontWeight.w700, 1.3),
    labelMedium: sans(base.labelMedium, 12, FontWeight.w700, 1.3),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: cs,
    scaffoldBackgroundColor: dark ? const Color(0xFF15100E) : const Color(0xFFFBF5F0),
    textTheme: text,
    appBarTheme: AppBarTheme(backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, titleTextStyle: text.titleLarge?.copyWith(color: cs.onSurface)),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: cs.surface, indicatorColor: red.withOpacity(.16), height: 68, surfaceTintColor: Colors.transparent),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)), padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14))),
    chipTheme: const ChipThemeData(shape: StadiumBorder(), side: BorderSide.none),
  );
}

class DhartiputraApp extends StatelessWidget {
  const DhartiputraApp({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
        valueListenable: themeMode,
        builder: (_, m, __) => ValueListenableBuilder<String>(valueListenable: lang, builder: (_, l, __) => MaterialApp(key: ValueKey(l), title: 'Dhartiputra', debugShowCheckedModeBanner: false, theme: _theme(Brightness.light), darkTheme: _theme(Brightness.dark), themeMode: m, home: const AuthGate())),
      );
}

Widget logo(BuildContext c, {double s = 22}) => Row(mainAxisSize: MainAxisSize.min, children: [
      Image.asset('assets/logo.png', width: s * 1.7, height: s * 1.7),
      SizedBox(width: s * .45),
      Text('Dhartiputra', style: display(s * 1.1, color: Theme.of(c).colorScheme.onSurface)),
    ]);

class Avatar extends StatelessWidget {
  final String name;
  final double r;
  final String? photo;
  const Avatar(this.name, {this.r = 20, this.photo, super.key});
  @override
  Widget build(BuildContext c) {
    final col = Colors.primaries[name.codeUnits.fold<int>(0, (a, b) => a + b) % Colors.primaries.length].shade700;
    final fallback = CircleAvatar(radius: r, backgroundColor: col, child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: r * .8)));
    if (photo == null || photo!.isEmpty) return fallback;
    return SizedBox(
      width: r * 2,
      height: r * 2,
      child: ClipOval(child: Image.network(photo!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => fallback, loadingBuilder: (_, child, p) => p == null ? child : fallback)),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsets pad;
  const Panel({required this.child, this.pad = const EdgeInsets.all(16), super.key});
  @override
  Widget build(BuildContext c) {
    final dark = Theme.of(c).brightness == Brightness.dark;
    return Container(
      padding: pad,
      decoration: BoxDecoration(
        color: Theme.of(c).colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: dark ? null : [BoxShadow(color: Colors.black.withOpacity(.06), blurRadius: 18, offset: const Offset(0, 6))],
        border: dark ? Border.all(color: Colors.white10) : null,
      ),
      child: child,
    );
  }
}

/// Shows sign-in, the invite screen, or the app, depending on who is signed in.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<M?> _me = _load();
  late final StreamSubscription _sub;
  Future<M?> _load() async {
    final u = db.auth.currentUser;
    if (u == null) return null;
    // The profile can take a moment to appear right after joining, so look a few times.
    for (var i = 0; i < 4; i++) {
      final r = await db.from('profiles').select().eq('id', u.id).maybeSingle();
      if (r != null) return M.from(r);
      await Future.delayed(const Duration(milliseconds: 500));
    }
    return null;
  }
  void reload() => setState(() => _me = _load());
  @override
  void initState() {
    super.initState();
    _sub = db.auth.onAuthStateChange.listen((_) => reload());
  }
  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    if (db.auth.currentUser == null) return SignInPage(onDone: reload);
    return FutureBuilder<M?>(
      future: _me,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        if (s.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Couldn’t load your profile: ${errText(s.error!)}', textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: reload, child: const Text('Try again')),
                ]),
              ),
            ),
          );
        }
        return s.data == null ? JoinPage(onDone: reload) : Shell(me: s.data!);
      },
    );
  }
}

Widget field(TextEditingController c, String hint, {bool obscure = false, int lines = 1, TextInputType? kb}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(controller: c, obscureText: obscure, maxLines: lines, keyboardType: kb, decoration: const InputDecoration(filled: true, border: softBorder).copyWith(labelText: hint)),
    );

class SignInPage extends StatefulWidget {
  final VoidCallback onDone;
  const SignInPage({required this.onDone, super.key});
  @override
  State<SignInPage> createState() => _SignInState();
}

class _SignInState extends State<SignInPage> {
  final email = TextEditingController(), code = TextEditingController();
  bool sent = false, busy = false, googleBusy = false;
  int wait = 0;
  Timer? timer;
  bool get canGoogle => Platform.isAndroid || Platform.isIOS;
  @override
  void dispose() {
    timer?.cancel();
    email.dispose();
    code.dispose();
    super.dispose();
  }
  void _cooldown() {
    timer?.cancel();
    setState(() => wait = 30);
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => wait--);
      if (wait <= 0) t.cancel();
    });
  }
  String _msg(Object x) {
    final m = errText(x), l = m.toLowerCase();
    if (l.contains('rate limit')) return 'Too many attempts. Please wait a few minutes and try again.';
    if (l.contains('token')) return 'That code isn’t right or has expired. Request a new one.';
    return m;
  }
  Future<void> google() async {
    setState(() => googleBusy = true);
    try {
      await db.auth.signInWithOAuth(OAuthProvider.google, redirectTo: _redirect, authScreenLaunchMode: LaunchMode.externalApplication);
    } catch (x) {
      if (mounted) toast(context, _msg(x));
    }
    if (mounted) setState(() => googleBusy = false);
  }
  Future<void> send() async {
    final e = email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) return toast(context, 'Enter a valid email address.');
    setState(() => busy = true);
    try {
      await db.auth.signInWithOtp(email: e, shouldCreateUser: true);
      if (mounted) {
        setState(() => sent = true);
        _cooldown();
      }
    } catch (x) {
      if (mounted) toast(context, _msg(x));
    }
    if (mounted) setState(() => busy = false);
  }
  Future<void> verify() async {
    final c = code.text.trim();
    if (c.length < 6) return toast(context, 'Enter the 6-digit code from your email.');
    setState(() => busy = true);
    try {
      await db.auth.verifyOTP(type: OtpType.email, email: email.text.trim(), token: c);
      widget.onDone();
    } catch (x) {
      if (mounted) toast(context, _msg(x));
    }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme, tt = Theme.of(context).textTheme;
    final muted = tt.bodySmall?.copyWith(color: cs.onSurfaceVariant);
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Center(child: logo(context, s: 28)),
              const SizedBox(height: 24),
              Text(tr('Sons and daughters of the soil, together.'), style: tt.headlineSmall),
              const SizedBox(height: 6),
              Text(tr('Sign in to join your community.'), style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
              const SizedBox(height: 24),
              if (canGoogle) ...[
                OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: googleBusy || busy ? null : google,
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('G', style: display(20, color: cs.primary)),
                    const SizedBox(width: 12),
                    Text(tr(googleBusy ? 'Opening Google…' : 'Continue with Google')),
                  ]),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  const Expanded(child: Divider()),
                  Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(tr('or'), style: muted)),
                  const Expanded(child: Divider()),
                ]),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: email,
                enabled: !sent,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                onSubmitted: (_) => send(),
                decoration: InputDecoration(filled: true, border: softBorder, labelText: tr('Email address')),
              ),
              const SizedBox(height: 12),
              if (sent) ...[
                Text('We sent a code to ${email.text.trim()}. Enter it below.', style: muted),
                const SizedBox(height: 8),
                TextField(
                  controller: code,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 10,
                  onSubmitted: (_) => verify(),
                  decoration: InputDecoration(filled: true, border: softBorder, labelText: tr('6-digit code'), counterText: ''),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton(onPressed: busy || googleBusy ? null : (sent ? verify : send), child: Text(tr(busy ? 'Please wait…' : sent ? 'Confirm code' : 'Send code'))),
              if (sent)
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            timer?.cancel();
                            setState(() {
                              sent = false;
                              wait = 0;
                              code.clear();
                            });
                          },
                    child: Text(tr('Change email')),
                  ),
                  TextButton(onPressed: busy || wait > 0 ? null : send, child: Text(wait > 0 ? 'Resend in ${wait}s' : tr('Resend code'))),
                ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class JoinPage extends StatefulWidget {
  final VoidCallback onDone;
  const JoinPage({required this.onDone, super.key});
  @override
  State<JoinPage> createState() => _JoinState();
}

class _JoinState extends State<JoinPage> {
  final name = TextEditingController(), role = TextEditingController(), city = TextEditingController(), bio = TextEditingController();
  bool busy = false;
  Future<void> join() async {
    if (name.text.trim().isEmpty) return toast(context, 'Add your name.');
    setState(() => busy = true);
    try {
      final row = {'name': name.text.trim(), 'role': role.text.trim().isEmpty ? 'Member' : role.text.trim(), 'city': city.text.trim(), 'bio': bio.text.trim()};
      final uid = db.auth.currentUser!.id;
      try {
        await db.from('profiles').insert({'id': uid, ...row});
      } on PostgrestException catch (e) {
        if (e.code != '23505') rethrow; // profile already exists: just save what was typed
        await db.from('profiles').update(row).eq('id', uid);
      }
      widget.onDone();
    } catch (x) {
      if (mounted) toast(context, errText(x));
    }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(child: logo(context, s: 28)),
                const SizedBox(height: 20),
                Text('Finish your profile', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                field(name, 'Full name'),
                field(role, 'What you do (e.g. Farmer, Designer)'),
                field(city, 'City or village'),
                field(bio, 'A line about you', lines: 2),
                FilledButton(onPressed: busy ? null : join, child: const Text('Join Dhartiputra')),
                TextButton(onPressed: () => db.auth.signOut(), child: const Text('Sign out')),
              ]),
            ),
          ),
        ),
      );
}

class Shell extends StatefulWidget {
  final M me;
  const Shell({required this.me, super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0, unread = 0;
  late M me = widget.me;
  RealtimeChannel? nch;
  static const dest = [('Home', Icons.home_outlined, Icons.home), ('Reels', Icons.video_library_outlined, Icons.video_library), ('Members', Icons.groups_outlined, Icons.groups), ('Chat', Icons.chat_bubble_outline, Icons.chat_bubble), ('Profile', Icons.person_outline, Icons.person)];
  @override
  void initState() {
    super.initState();
    _people();
    _unread();
    initPush();
    nch = db.channel('notif').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'notifications', filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: widget.me['id']), callback: (_) => _unread()).subscribe();
  }
  @override
  void dispose() {
    if (nch != null) db.removeChannel(nch!);
    super.dispose();
  }
  Future<void> _unread() async {
    final r = await db.from('notifications').select('id').eq('user_id', widget.me['id']).eq('read', false);
    if (mounted) setState(() => unread = r.length);
  }
  void _setMe(M m) {
    setState(() => me = m);
    _people();
  }
  Future<void> _people() async {
    final r = await db.from('profiles').select();
    people = {for (final p in r) p['id'] as String: M.from(p)};
    final b = await db.from('blocks').select('blocked');
    blocked = {for (final x in b) x['blocked'] as String};
    if (mounted) setState(() {});
  }
  @override
  Widget build(BuildContext c) {
    final pages = [HomePage(me: me, onChanged: _setMe), ReelsPage(me: me), MembersPage(me: me), ChatPage(me: me), ProfilePage(me: me, onChanged: _setMe)];
    final wide = MediaQuery.sizeOf(c).width >= 800;
    final dark = Theme.of(c).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: logo(c, s: 19)),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined)),
            onPressed: () async {
              await Navigator.push(c, MaterialPageRoute(builder: (_) => NotificationsPage(me: me)));
              _unread();
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu',
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'explore') {
                Navigator.push(c, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(tr('Explore'))), body: ExplorePage(me: me))));
              } else if (v == 'theme') {
                themeMode.value = dark ? ThemeMode.light : ThemeMode.dark;
              } else if (v == 'en' || v == 'hi') {
                setLang(v);
              } else if (v == 'admin') {
                Navigator.push(c, MaterialPageRoute(builder: (_) => AdminPage(me: me)));
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'explore', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.explore_outlined), title: Text(tr('Explore')))),
              PopupMenuItem(value: 'theme', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: Icon(dark ? Icons.light_mode : Icons.dark_mode), title: Text(dark ? 'Light mode' : 'Dark mode'))),
              const PopupMenuDivider(),
              PopupMenuItem(value: 'en', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.translate), title: const Text('English'), trailing: lang.value == 'en' ? const Icon(Icons.check, size: 18) : null)),
              PopupMenuItem(value: 'hi', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.translate), title: const Text('हिन्दी'), trailing: lang.value == 'hi' ? const Icon(Icons.check, size: 18) : null)),
              if (me['is_admin'] == true || me['is_moderator'] == true) ...[
                const PopupMenuDivider(),
                PopupMenuItem(value: 'admin', child: ListTile(dense: true, contentPadding: EdgeInsets.zero, leading: const Icon(Icons.admin_panel_settings_outlined), title: Text(me['is_admin'] == true ? 'Admin panel' : 'Moderator tools'))),
              ],
            ],
          ),
          Padding(padding: const EdgeInsets.only(left: 2, right: 12), child: InkWell(customBorder: const CircleBorder(), onTap: () => setState(() => i = 4), child: Avatar(me['name'], r: 16, photo: me['photo']))),
        ],
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: i,
                labelType: NavigationRailLabelType.all,
                backgroundColor: Theme.of(c).colorScheme.surface,
                leading: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Image.asset('assets/logo.png', width: 44, height: 44)),
                onDestinationSelected: (v) => setState(() => i = v),
                destinations: [for (final d in dest) NavigationRailDestination(icon: Icon(d.$2), selectedIcon: Icon(d.$3), label: Text(tr(d.$1)))],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: pages[i]),
            ])
          : pages[i],
      bottomNavigationBar: wide
          ? null
          : NavigationBar(selectedIndex: i, onDestinationSelected: (v) => setState(() => i = v), destinations: [for (final d in dest) NavigationDestination(icon: Icon(d.$2), selectedIcon: Icon(d.$3), label: tr(d.$1))]),
    );
  }
}

class HomePage extends StatefulWidget {
  final M me;
  final void Function(M)? onChanged;
  const HomePage({required this.me, this.onChanged, super.key});
  @override
  State<HomePage> createState() => _HomeState();
}

class _HomeState extends State<HomePage> {
  List<M> posts = [], rooms = [], stories = [], notes = [];
  String? room;
  Uint8List? img;
  bool busy = false;
  final t = TextEditingController();
  RealtimeChannel? ch;
  @override
  void initState() {
    super.initState();
    _init();
    ch = db.channel('feed').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'posts', callback: (_) => _load()).onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'likes', callback: (_) => _load()).onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'comments', callback: (_) => _load()).subscribe();
  }
  @override
  void dispose() {
    if (ch != null) db.removeChannel(ch!);
    t.dispose();
    super.dispose();
  }
  Future<void> _init() async {
    rooms = (await db.from('rooms').select().order('name')).map((e) => M.from(e)).toList();
    room = rooms.isNotEmpty ? rooms.first['id'] as String : null;
    await _load();
    await _loadStories();
    await _loadNotes();
  }
  Future<void> _load() async {
    final r = await db.from('posts').select('*, likes(user_id), comments(count)').order('created_at', ascending: false).limit(60);
    final l = r.map((e) => M.from(e)).toList();
    if (mounted) setState(() => posts = [...l.where((x) => x['pinned'] == true), ...l.where((x) => x['pinned'] != true)]);
  }
  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (x != null) {
      img = await x.readAsBytes();
      setState(() {});
    }
  }
  Future<void> _post() async {
    if (t.text.trim().isEmpty && img == null) return;
    setState(() => busy = true);
    try {
      String? url;
      if (img != null) {
        final path = '${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await db.storage.from('media').uploadBinary(path, img!, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        url = db.storage.from('media').getPublicUrl(path);
      }
      await db.from('posts').insert({'body': t.text.trim(), 'media_url': url, 'room_id': room});
      t.clear();
      img = null;
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
    if (mounted) setState(() => busy = false);
  }
  Future<void> _comments(dynamic id) async {
    await showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => CommentsSheet(postId: id, me: widget.me));
    _load();
  }
  Future<void> _loadStories() async {
    final since = DateTime.now().toUtc().subtract(const Duration(hours: 24)).toIso8601String();
    final r = await db.from('stories').select().gt('created_at', since).order('created_at', ascending: false);
    if (mounted) setState(() => stories = r.map((e) => M.from(e)).toList());
  }
  Future<void> _addStory() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85);
    if (x == null) return;
    try {
      final path = 'stories/${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.jpg';
      await db.storage.from('media').uploadBinary(path, await x.readAsBytes(), fileOptions: const FileOptions(contentType: 'image/jpeg'));
      await db.from('stories').insert({'media_url': db.storage.from('media').getPublicUrl(path)});
      await _loadStories();
      if (mounted) toast(context, 'Story shared for 24 hours.');
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  Widget _storyRow() {
    final by = <String, List<M>>{};
    for (final s in stories) {
      by.putIfAbsent(s['author'] as String, () => []).add(s);
    }
    final cs = Theme.of(context).colorScheme;
    Widget bubble(Widget a, String label, VoidCallback tap, {bool ring = true}) => InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(40),
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Column(children: [
              Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, gradient: ring ? sunrise : null, color: ring ? null : cs.outlineVariant), child: Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surface), child: a)),
              const SizedBox(height: 4),
              SizedBox(width: 64, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12))),
            ]),
          ),
        );
    return SizedBox(
      height: 96,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        bubble(Stack(children: [Avatar(widget.me['name'], r: 26, photo: widget.me['photo']), Positioned(right: 0, bottom: 0, child: CircleAvatar(radius: 10, backgroundColor: cs.primary, child: Icon(Icons.add, size: 14, color: cs.onPrimary)))]), 'Your story', _addStory, ring: false),
        for (final e in by.entries) bubble(Avatar(nameOf(e.key), r: 26, photo: people[e.key]?['photo']), nameOf(e.key).split(' ').first, () => Navigator.push(context, MaterialPageRoute(builder: (_) => StoryViewerPage(stories: e.value.reversed.toList())))),
      ]),
    );
  }
  Future<void> _loadNotes() async {
    try {
      final r = await db.from('announcements').select().eq('active', true).order('created_at', ascending: false).limit(3);
      if (mounted) setState(() => notes = r.map((e) => M.from(e)).toList());
    } catch (_) {}
  }
  Widget _banner(IconData icon, String text, Color color) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(16), border: Border.all(color: color.withOpacity(.35))),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color), const SizedBox(width: 10), Expanded(child: Text(text))]),
      );
  Widget _hero() {
    final first = widget.me['name'].toString().split(' ').first;
    final incomplete = (widget.me['gotra'] ?? '').toString().isEmpty || (widget.me['mobile'] ?? '').toString().isEmpty;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(gradient: sunrise, borderRadius: BorderRadius.circular(24)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Ram Ram, $first', style: display(26, color: Colors.white)),
        const SizedBox(height: 4),
        const Text('See what your community is sharing today.', style: TextStyle(color: Colors.white)),
        if (incomplete) ...[
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFD62B1F)),
            onPressed: () async {
              final m = await Navigator.push<M>(context, MaterialPageRoute(builder: (_) => EditProfilePage(me: widget.me)));
              if (m != null) widget.onChanged?.call(m);
            },
            child: const Text('Complete your member card'),
          ),
        ],
      ]),
    );
  }
  Widget _card(M p) {
    final me = widget.me['id'];
    final likes = p['likes'] as List;
    final liked = likes.any((l) => l['user_id'] == me);
    final isMod = widget.me['is_admin'] == true || widget.me['is_moderator'] == true;
    final canDelete = p['author'] == me || isMod;
    final cl = p['comments'] as List, cc = cl.isEmpty ? 0 : cl.first['count'];
    final rn = rooms.where((r) => r['id'] == p['room_id']).map((r) => r['name']).firstOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Avatar(nameOf(p['author']), photo: people[p['author']]?['photo']),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nameOf(p['author']), style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${ago(p['created_at'])}${rn != null ? ' · $rn' : ''}${p['pinned'] == true ? ' · Pinned' : ''}', style: Theme.of(context).textTheme.bodySmall),
            ])),
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (v) async {
                try {
                  if (v == 'del') {
                    await db.from('posts').delete().eq('id', p['id']);
                  } else if (v == 'edit') {
                    final n = await askText(context, 'Edit post', initial: (p['body'] ?? '').toString(), ok: 'Save', skip: false);
                    if (n != null) {
                      await db.from('posts').update({'body': n}).eq('id', p['id']);
                      await _load();
                    }
                  } else if (v == 'pin') {
                    await db.from('posts').update({'pinned': p['pinned'] != true}).eq('id', p['id']);
                    await _load();
                  } else if (v == 'report') {
                    final why = await askText(context, 'Why are you reporting this?');
                    if (why != null) {
                      await db.from('reports').insert({'post_id': p['id'], 'reason': why.isEmpty ? 'No reason given' : why});
                      if (mounted) toast(context, 'Thanks. A moderator will take a look.');
                    }
                  }
                } catch (e) {
                  if (mounted) toast(context, errText(e));
                }
              },
              itemBuilder: (_) => [
                if (isMod) PopupMenuItem(value: 'pin', child: Text(p['pinned'] == true ? 'Unpin' : 'Pin to top')),
                if (p['author'] != me) const PopupMenuItem(value: 'report', child: Text('Report')),
                if (p['author'] == me) const PopupMenuItem(value: 'edit', child: Text('Edit')),
                if (canDelete) const PopupMenuItem(value: 'del', child: Text('Delete')),
              ],
            ),
          ]),
          if ((p['body'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(p['body'], style: Theme.of(context).textTheme.bodyLarge)),
          if (p['media_url'] != null) Padding(padding: const EdgeInsets.only(top: 10), child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(p['media_url'], fit: BoxFit.cover, width: double.infinity))),
          const SizedBox(height: 4),
          Row(children: [
            TextButton.icon(
              onPressed: () => liked ? db.from('likes').delete().match({'post_id': p['id'], 'user_id': me}) : db.from('likes').insert({'post_id': p['id']}),
              icon: Icon(liked ? Icons.thumb_up : Icons.thumb_up_outlined, size: 20),
              label: Text('${likes.length}'),
            ),
            TextButton.icon(onPressed: () => _comments(p['id']), icon: const Icon(Icons.mode_comment_outlined, size: 20), label: Text('$cc')),
          ]),
        ]),
      ),
    );
  }
  @override
  Widget build(BuildContext context) => narrow(RefreshIndicator(
      onRefresh: () async {
        await _load();
        await _loadStories();
        await _loadNotes();
      },
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), children: [
        if (widget.me['suspended'] == true) _banner(Icons.block, 'Your account is suspended. You can read, but you can’t post or chat right now.', Theme.of(context).colorScheme.error),
        for (final n in notes) _banner(Icons.campaign_outlined, n['body'].toString(), Theme.of(context).colorScheme.primary),
        _hero(),
        _storyRow(),
        const SizedBox(height: 8),
        Panel(
          child: Column(children: [
            Row(children: [
              Avatar(widget.me['name'], photo: widget.me['photo']),
              const SizedBox(width: 10),
              Expanded(child: TextField(controller: t, minLines: 1, maxLines: 5, decoration: InputDecoration(hintText: '${tr('What’s on your mind')}, ${widget.me['name'].toString().split(' ').first}?', border: InputBorder.none))),
            ]),
            const Divider(),
            Row(children: [
              IconButton(tooltip: 'Add photo', icon: Icon(Icons.photo_outlined, color: img != null ? Theme.of(context).colorScheme.primary : null), onPressed: _pick),
              if (img != null) const Text('Photo added'),
              const Spacer(),
              if (rooms.isNotEmpty) DropdownButton<String>(value: room, underline: const SizedBox(), items: [for (final r in rooms) DropdownMenuItem(value: r['id'] as String, child: Text(r['name']))], onChanged: (v) => setState(() => room = v)),
              const SizedBox(width: 8),
              FilledButton(onPressed: busy ? null : _post, child: Text(tr('Post'))),
            ]),
          ]),
        ),
        if (posts.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('Nothing here yet. Be the first to share something with the chaupal.')),
        ...posts.map(_card),
      ])));
}

String? _s(dynamic v) {
  final x = v?.toString().trim();
  return (x == null || x.isEmpty) ? null : x;
}

int? ageOf(M m) => (m['age'] as num?)?.toInt();

String subtitleOf(M m) {
  final r = _s(m['role']);
  final j = [r == 'Member' ? null : r, _s(m['native_city']) ?? _s(m['city'])].whereType<String>().join(' · ');
  return j.isEmpty ? 'Community member' : j;
}

String fmtDate(dynamic iso) {
  final d = DateTime.tryParse((iso ?? '').toString());
  if (d == null) return '';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return '${d.day} ${m[d.month - 1]} ${d.year}';
}

Future<void> openUrl(BuildContext c, String url) async {
  try {
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication) && c.mounted) toast(c, 'Couldn’t open that on this device.');
  } catch (_) {
    if (c.mounted) toast(c, 'Couldn’t open that on this device.');
  }
}

String waLink(String n) {
  final d = n.replaceAll(RegExp(r'[^0-9]'), '');
  return 'https://wa.me/${d.length == 10 ? '91$d' : d}';
}

class Tag extends StatelessWidget {
  final String text;
  final IconData? icon;
  const Tag(this.text, {this.icon, super.key});
  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: p.withOpacity(.12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: p), const SizedBox(width: 4)],
        Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p)),
      ]),
    );
  }
}

enum MemberSort { nameAsc, nameDesc, ageAsc, ageDesc, newest }

const memberSortLabels = {
  MemberSort.nameAsc: 'Name, A to Z',
  MemberSort.nameDesc: 'Name, Z to A',
  MemberSort.ageAsc: 'Age, youngest first',
  MemberSort.ageDesc: 'Age, oldest first',
  MemberSort.newest: 'Recently joined',
};

String normText(dynamic v) => (v ?? '').toString().trim().toLowerCase();

String niceText(String v) => v.trim().split(RegExp(r'\s+')).map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1).toLowerCase()).join(' ');

Map<String, String> labelMap(Iterable<M> all, List<String> fields) {
  final out = <String, String>{};
  for (final p in all) {
    for (final f in fields) {
      final raw = _s(p[f]);
      if (raw != null) out.putIfAbsent(normText(raw), () => raw == raw.toLowerCase() ? niceText(raw) : raw);
    }
  }
  return out;
}

List<(String, String, int)> facet(Iterable<M> all, List<String> fields, {Set<String> skip = const {}}) {
  final labels = labelMap(all, fields);
  final counts = <String, int>{};
  for (final p in all) {
    final seen = <String>{};
    for (final f in fields) {
      final k = normText(p[f]);
      if (k.isEmpty || skip.contains(k) || !seen.add(k)) continue;
      counts[k] = (counts[k] ?? 0) + 1;
    }
  }
  final out = [for (final k in counts.keys) (k, labels[k] ?? niceText(k), counts[k]!)];
  out.sort((a, b) => b.$3 != a.$3 ? b.$3.compareTo(a.$3) : a.$2.compareTo(b.$2));
  return out;
}

class MemberFilter {
  Set<String> genders = {}, gotras = {}, states = {}, nativeCities = {}, cities = {}, occupations = {};
  RangeValues? age;
  int joinedDays = 0;
  bool hasMobile = false, hasWhatsapp = false, hasEmail = false, hasPhoto = false, staffOnly = false;
  int get count =>
      [genders, gotras, states, nativeCities, cities, occupations].where((s) => s.isNotEmpty).length +
      (age != null ? 1 : 0) +
      (joinedDays > 0 ? 1 : 0) +
      [hasMobile, hasWhatsapp, hasEmail, hasPhoto, staffOnly].where((b) => b).length;
  bool get any => count > 0;
  MemberFilter copy() => MemberFilter()
    ..genders = {...genders}
    ..gotras = {...gotras}
    ..states = {...states}
    ..nativeCities = {...nativeCities}
    ..cities = {...cities}
    ..occupations = {...occupations}
    ..age = age
    ..joinedDays = joinedDays
    ..hasMobile = hasMobile
    ..hasWhatsapp = hasWhatsapp
    ..hasEmail = hasEmail
    ..hasPhoto = hasPhoto
    ..staffOnly = staffOnly;
  bool matches(M p) {
    if (genders.isNotEmpty && !genders.contains(normText(p['gender']))) return false;
    if (gotras.isNotEmpty && !gotras.contains(normText(p['gotra']))) return false;
    if (states.isNotEmpty && !states.contains(normText(p['native_state']))) return false;
    if (nativeCities.isNotEmpty && !nativeCities.contains(normText(p['native_city']))) return false;
    if (cities.isNotEmpty && !cities.contains(normText(p['city'])) && !cities.contains(normText(p['work_city']))) return false;
    if (occupations.isNotEmpty && !occupations.contains(normText(p['role']))) return false;
    final r = age;
    if (r != null) {
      final a = ageOf(p);
      if (a == null || a < r.start.round() || a > r.end.round()) return false;
    }
    if (hasMobile && _s(p['mobile']) == null) return false;
    if (hasWhatsapp && _s(p['whatsapp']) == null) return false;
    if (hasEmail && _s(p['contact_email']) == null) return false;
    if (hasPhoto && _s(p['photo']) == null) return false;
    if (staffOnly && p['is_admin'] != true && p['is_moderator'] != true) return false;
    if (joinedDays > 0) {
      final d = DateTime.tryParse((p['created_at'] ?? '').toString());
      if (d == null || DateTime.now().difference(d).inDays > joinedDays) return false;
    }
    return true;
  }
}

class _ChipGroup extends StatefulWidget {
  final List<(String, String, int)> options;
  final Set<String> selected;
  final VoidCallback onChanged;
  const _ChipGroup({required this.options, required this.selected, required this.onChanged});
  @override
  State<_ChipGroup> createState() => _ChipGroupState();
}

class _ChipGroupState extends State<_ChipGroup> {
  bool open = false;
  @override
  Widget build(BuildContext context) {
    final o = widget.options, s = widget.selected;
    final shown = open ? o : [...o.take(10), ...o.skip(10).where((x) => s.contains(x.$1))];
    return Wrap(spacing: 8, runSpacing: 4, children: [
      for (final x in shown)
        FilterChip(
          label: Text('${x.$2} (${x.$3})'),
          selected: s.contains(x.$1),
          onSelected: (v) {
            if (v) {
              s.add(x.$1);
            } else {
              s.remove(x.$1);
            }
            widget.onChanged();
          },
        ),
      if (o.length > 10) ActionChip(label: Text(open ? 'Show fewer' : 'Show all ${o.length}'), onPressed: () => setState(() => open = !open)),
    ]);
  }
}

class MemberFilterSheet extends StatefulWidget {
  final List<M> all;
  final MemberFilter start;
  const MemberFilterSheet({required this.all, required this.start, super.key});
  @override
  State<MemberFilterSheet> createState() => _MemberFilterSheetState();
}

class _MemberFilterSheetState extends State<MemberFilterSheet> {
  late MemberFilter f = widget.start.copy();
  late final genders = facet(widget.all, const ['gender']);
  late final gotras = facet(widget.all, const ['gotra']);
  late final states = facet(widget.all, const ['native_state']);
  late final nativeCities = facet(widget.all, const ['native_city']);
  late final cities = facet(widget.all, const ['city', 'work_city']);
  late final roles = facet(widget.all, const ['role'], skip: const {'member'});
  late final ages = widget.all.map(ageOf).whereType<int>().toList();
  Widget _section(String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          child,
        ]),
      );
  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final matches = widget.all.where(f.matches).length;
    final lo = ages.isEmpty ? 0.0 : ages.reduce((a, b) => a < b ? a : b).toDouble();
    final hi = ages.isEmpty ? 0.0 : ages.reduce((a, b) => a > b ? a : b).toDouble();
    final cur = f.age ?? RangeValues(lo, hi);
    final r = RangeValues(cur.start.clamp(lo, hi).toDouble(), cur.end.clamp(lo, hi).toDouble());
    void refresh() => setState(() {});
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
        child: Row(children: [
          Expanded(child: Text(tr('Filters'), style: tt.titleLarge)),
          TextButton(onPressed: f.any ? () => setState(() => f = MemberFilter()) : null, child: Text(tr('Reset'))),
        ]),
      ),
      const Divider(height: 1),
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 16, 20, 16), children: [
          if (genders.isNotEmpty) _section('Gender', _ChipGroup(options: genders, selected: f.genders, onChanged: refresh)),
          if (ages.length > 1 && hi > lo)
            _section(
              f.age == null ? 'Age' : 'Age: ${r.start.round()} to ${r.end.round()} years',
              RangeSlider(
                values: r,
                min: lo,
                max: hi,
                divisions: (hi - lo).round(),
                labels: RangeLabels('${r.start.round()}', '${r.end.round()}'),
                onChanged: (v) => setState(() => f.age = (v.start <= lo && v.end >= hi) ? null : v),
              ),
            ),
          if (gotras.isNotEmpty) _section('Gotra', _ChipGroup(options: gotras, selected: f.gotras, onChanged: refresh)),
          if (states.isNotEmpty) _section('Native state', _ChipGroup(options: states, selected: f.states, onChanged: refresh)),
          if (nativeCities.isNotEmpty) _section('Native city', _ChipGroup(options: nativeCities, selected: f.nativeCities, onChanged: refresh)),
          if (cities.isNotEmpty) _section('Current or work city', _ChipGroup(options: cities, selected: f.cities, onChanged: refresh)),
          if (roles.isNotEmpty) _section('Occupation', _ChipGroup(options: roles, selected: f.occupations, onChanged: refresh)),
          _section(
            'Joined',
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final d in const [(0, 'Any time'), (7, 'Last 7 days'), (30, 'Last 30 days'), (90, 'Last 90 days')])
                ChoiceChip(label: Text(d.$2), selected: f.joinedDays == d.$1, onSelected: (_) => setState(() => f.joinedDays = d.$1)),
            ]),
          ),
          _section(
            'Contact details',
            Wrap(spacing: 8, runSpacing: 4, children: [
              FilterChip(label: const Text('Has mobile'), selected: f.hasMobile, onSelected: (v) => setState(() => f.hasMobile = v)),
              FilterChip(label: const Text('Has WhatsApp'), selected: f.hasWhatsapp, onSelected: (v) => setState(() => f.hasWhatsapp = v)),
              FilterChip(label: const Text('Has email'), selected: f.hasEmail, onSelected: (v) => setState(() => f.hasEmail = v)),
              FilterChip(label: const Text('Has photo'), selected: f.hasPhoto, onSelected: (v) => setState(() => f.hasPhoto = v)),
            ]),
          ),
          _section('Community role', FilterChip(label: const Text('Admins and moderators only'), selected: f.staffOnly, onSelected: (v) => setState(() => f.staffOnly = v))),
        ]),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.pop(context, f), child: Text(matches == 1 ? 'Show 1 member' : 'Show $matches members')),
          ),
        ),
      ),
    ]);
  }
}

class MembersPage extends StatefulWidget {
  final M me;
  const MembersPage({required this.me, super.key});
  @override
  State<MembersPage> createState() => _MembersState();
}

class _MembersState extends State<MembersPage> {
  String q = '', by = 'All';
  MemberSort sort = MemberSort.nameAsc;
  MemberFilter filter = MemberFilter();
  static const fields = ['All', 'Name', 'Gotra', 'City', 'Mobile'];
  Future<void> _refresh() async {
    final r = await db.from('profiles').select();
    people = {for (final p in r) p['id'] as String: M.from(p)};
    if (mounted) setState(() {});
  }
  String _hay(M p) => switch (by) {
        'Name' => '${p['name']}',
        'Gotra' => '${p['gotra']}',
        'City' => '${p['native_city']} ${p['native_state']} ${p['city']} ${p['work_city']}',
        'Mobile' => '${p['mobile']} ${p['whatsapp']}',
        _ => '${p['name']} ${p['role']} ${p['gotra']} ${p['city']} ${p['native_city']} ${p['native_state']} ${p['work_city']} ${p['mobile']} ${(p['tags'] as List?)?.join(' ') ?? ''}',
      };
  int _cmp(M a, M b) {
    int name() => a['name'].toString().toLowerCase().compareTo(b['name'].toString().toLowerCase());
    final x = ageOf(a), y = ageOf(b);
    return switch (sort) {
      MemberSort.nameDesc => -name(),
      MemberSort.ageAsc => x == null ? (y == null ? name() : 1) : y == null ? -1 : (x != y ? x.compareTo(y) : name()),
      MemberSort.ageDesc => x == null ? (y == null ? name() : 1) : y == null ? -1 : (x != y ? y.compareTo(x) : name()),
      MemberSort.newest => '${b['created_at']}'.compareTo('${a['created_at']}'),
      _ => name(),
    };
  }
  Future<void> _openFilters(List<M> all) async {
    final r = await showModalBottomSheet<MemberFilter>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (_) => FractionallySizedBox(heightFactor: .92, child: MemberFilterSheet(all: all, start: filter)),
    );
    if (r != null) setState(() => filter = r);
  }
  List<(String, VoidCallback)> _active(Map<String, String> lab) {
    final f = filter, a = f.age;
    String name(String k) => lab[k] ?? niceText(k);
    return [
      for (final k in f.genders) (name(k), () => f.genders.remove(k)),
      for (final k in f.gotras) ('Gotra: ${name(k)}', () => f.gotras.remove(k)),
      for (final k in f.states) ('State: ${name(k)}', () => f.states.remove(k)),
      for (final k in f.nativeCities) ('Native city: ${name(k)}', () => f.nativeCities.remove(k)),
      for (final k in f.cities) ('City: ${name(k)}', () => f.cities.remove(k)),
      for (final k in f.occupations) ('Occupation: ${name(k)}', () => f.occupations.remove(k)),
      if (a != null) ('Age ${a.start.round()} to ${a.end.round()}', () => f.age = null),
      if (f.joinedDays > 0) ('Joined in the last ${f.joinedDays} days', () => f.joinedDays = 0),
      if (f.hasMobile) ('Has mobile', () => f.hasMobile = false),
      if (f.hasWhatsapp) ('Has WhatsApp', () => f.hasWhatsapp = false),
      if (f.hasEmail) ('Has email', () => f.hasEmail = false),
      if (f.hasPhoto) ('Has photo', () => f.hasPhoto = false),
      if (f.staffOnly) ('Admins and moderators', () => f.staffOnly = false),
    ];
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme, tt = Theme.of(context).textTheme;
    final all = people.values.where((p) => !blocked.contains(p['id'])).toList();
    final labels = labelMap(all, const ['gotra', 'native_state', 'native_city', 'city', 'work_city', 'role', 'gender']);
    final l = all.where((p) => filter.matches(p) && _hay(p).toLowerCase().contains(q.trim().toLowerCase())).toList()..sort(_cmp);
    final active = _active(labels);
    return narrow(RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
        Row(children: [
          Expanded(child: Text(tr('Members'), style: tt.headlineSmall)),
          Tag('${l.length} ${l.length == 1 ? 'member' : 'members'}', icon: Icons.groups_outlined),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: TextField(onChanged: (v) => setState(() => q = v), decoration: InputDecoration(filled: true, border: softBorder, prefixIcon: const Icon(Icons.search), hintText: by == 'All' ? 'Search name, gotra, city, mobile…' : 'Search by ${by.toLowerCase()}'))),
          const SizedBox(width: 6),
          PopupMenuButton<MemberSort>(
            tooltip: tr('Sort'),
            initialValue: sort,
            icon: const Icon(Icons.swap_vert),
            onSelected: (v) => setState(() => sort = v),
            itemBuilder: (_) => [for (final e in memberSortLabels.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
          ),
          Badge(
            isLabelVisible: filter.any,
            label: Text('${filter.count}'),
            child: IconButton.filledTonal(tooltip: tr('Filters'), icon: const Icon(Icons.tune), onPressed: () => _openFilters(all)),
          ),
        ]),
        const SizedBox(height: 10),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final f in fields) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(f), selected: by == f, onSelected: (_) => setState(() => by = f))),
          ]),
        ),
        if (active.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final a in active) InputChip(label: Text(a.$1), onDeleted: () => setState(a.$2)),
              ActionChip(label: Text(tr('Clear filters')), onPressed: () => setState(() => filter = MemberFilter())),
            ]),
          ),
        const SizedBox(height: 6),
        if (l.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Column(children: [
                const Text('No members match your search or filters.', textAlign: TextAlign.center),
                if (filter.any) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonal(onPressed: () => setState(() => filter = MemberFilter()), child: Text(tr('Clear filters'))),
                ],
              ]),
            ),
          ),
        for (final m in l)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Panel(
              pad: EdgeInsets.zero,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemberPage(me: widget.me, m: m))),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Avatar(m['name'], r: 28, photo: m['photo']),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(child: Text(m['name'], maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleMedium)),
                          if (m['id'] == widget.me['id']) const Padding(padding: EdgeInsets.only(left: 6), child: Tag('You')),
                        ]),
                        Text(subtitleOf(m), maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 4, children: [
                          if (_s(m['gotra']) != null) Tag(m['gotra'], icon: Icons.account_tree_outlined),
                          if (ageOf(m) != null) Tag('${ageOf(m)} yrs'),
                          if (m['is_admin'] == true) const Tag('Admin') else if (m['is_moderator'] == true) const Tag('Moderator'),
                        ]),
                      ]),
                    ),
                    if (_s(m['mobile']) != null && m['id'] != widget.me['id']) IconButton.filledTonal(tooltip: 'Call', icon: const Icon(Icons.call, size: 20), onPressed: () => openUrl(context, 'tel:${m['mobile']}')),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    ));
  }
}

Widget infoPanel(BuildContext c, String title, List<(String, String?)> rows) {
  final have = rows.where((r) => _s(r.$2) != null).toList();
  if (have.isEmpty) return const SizedBox.shrink();
  final cs = Theme.of(c).colorScheme;
  return Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: display(16, color: cs.primary)),
        const SizedBox(height: 8),
        for (final r in have)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 118, child: Text(r.$1, style: TextStyle(color: cs.onSurfaceVariant))),
              Expanded(child: SelectableText(r.$2!, style: Theme.of(c).textTheme.titleSmall)),
            ]),
          ),
      ]),
    ),
  );
}

Widget memberSections(BuildContext c, M m, {Map<String, dynamic>? priv}) {
  final age = ageOf(m);
  String join(List<dynamic> p) => p.map(_s).whereType<String>().join(', ');
  return Column(children: [
    infoPanel(c, 'About', [('Bio', _s(m['bio'])), ('Interests', (m['tags'] as List?)?.join(', '))]),
    infoPanel(c, 'Personal', [
      ('Gender', _s(m['gender']) == null ? null : '${m['gender']}'[0].toUpperCase() + '${m['gender']}'.substring(1)),
      ('Age', age == null ? null : '$age years'),
      ('Date of birth', priv == null ? null : fmtDate(priv['dob'])),
      ('Anniversary', priv == null ? null : fmtDate(priv['anniversary'])),
      ('Gotra', _s(m['gotra'])),
      ('Duty / occupation', _s(m['role'])),
      ('Current city', _s(m['city'])),
    ]),
    infoPanel(c, 'Contact', [('Email', _s(m['contact_email'])), ('Mobile', _s(m['mobile'])), ('WhatsApp', _s(m['whatsapp']))]),
    infoPanel(c, 'Native place', [('Address', join([m['native_address'], m['native_city'], m['native_state']]))]),
    infoPanel(c, 'Work', [('Address', join([m['work_address'], m['work_city'], m['work_state']]))]),
  ]);
}

Widget memberHero(BuildContext c, M m) => Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      decoration: BoxDecoration(gradient: sunrise, borderRadius: BorderRadius.circular(28)),
      child: Column(children: [
        Container(padding: const EdgeInsets.all(4), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: Avatar(m['name'], r: 52, photo: m['photo'])),
        const SizedBox(height: 12),
        Text(m['name'], textAlign: TextAlign.center, style: display(26, color: Colors.white)),
        Text(subtitleOf(m), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.center, children: [
          if (_s(m['gotra']) != null) _HeroTag('Gotra: ${m['gotra']}'),
          if (ageOf(m) != null) _HeroTag('${ageOf(m)} yrs'),
          if (m['is_admin'] == true) const _HeroTag('Admin') else if (m['is_moderator'] == true) const _HeroTag('Moderator'),
        ]),
      ]),
    );

class _HeroTag extends StatelessWidget {
  final String text;
  const _HeroTag(this.text);
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

class MemberPage extends StatefulWidget {
  final M me, m;
  const MemberPage({required this.me, required this.m, super.key});
  @override
  State<MemberPage> createState() => _MemberPageState();
}

class _MemberPageState extends State<MemberPage> {
  @override
  Widget build(BuildContext context) {
    final m = widget.m, self = m['id'] == widget.me['id'];
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (!self)
            PopupMenuButton<String>(
              tooltip: 'More',
              onSelected: (v) async {
                if (v == 'report') {
                  if (await reportMember(context, m)) {
                    if (!mounted) return;
                    toast(context, 'Report sent. A moderator will review it.');
                    if (blocked.contains(m['id'])) Navigator.pop(context);
                  }
                } else if (await confirm(context, 'Block ${m['name']}? You won’t see their posts or messages, and they can’t message you.')) {
                  await setBlock(context, m['id'], true);
                  if (mounted) Navigator.pop(context);
                }
              },
              itemBuilder: (_) => [PopupMenuItem(value: 'report', child: Text(tr('Report'))), PopupMenuItem(value: 'block', child: Text(tr('Block')))],
            ),
        ],
      ),
      body: narrow(ListView(padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
        memberHero(context, m),
        if (!self)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(children: [
              if (_s(m['mobile']) != null) Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: FilledButton.icon(onPressed: () => openUrl(context, 'tel:${m['mobile']}'), icon: const Icon(Icons.call), label: const Text('Call')))),
              if (_s(m['whatsapp']) != null) Expanded(child: Padding(padding: const EdgeInsets.only(right: 8), child: FilledButton.tonalIcon(onPressed: () => openUrl(context, waLink(m['whatsapp'])), icon: const Icon(Icons.chat), label: const Text('WhatsApp')))),
              Expanded(child: FilledButton.tonalIcon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(me: widget.me, other: m))), icon: const Icon(Icons.chat_bubble_outline), label: const Text('Message'))),
            ]),
          ),
        memberSections(context, m),
      ])),
    );
  }
}

const reportReasons = ['Harassment or abuse', 'Fake or impersonating profile', 'Inappropriate photo or content', 'Spam or scam', 'Wrong or misleading information', 'Something else'];

Future<bool> reportMember(BuildContext c, M m) async => await showDialog<bool>(context: c, builder: (_) => ReportMemberDialog(m: m)) ?? false;

class ReportMemberDialog extends StatefulWidget {
  final M m;
  const ReportMemberDialog({required this.m, super.key});
  @override
  State<ReportMemberDialog> createState() => _ReportMemberState();
}

class _ReportMemberState extends State<ReportMemberDialog> {
  final why = TextEditingController();
  String? category, error;
  bool alsoBlock = false, busy = false;
  @override
  void dispose() {
    why.dispose();
    super.dispose();
  }
  Future<void> _send() async {
    final text = why.text.trim();
    if (category == null) return setState(() => error = 'Choose what best describes the problem.');
    if (text.length < 10) return setState(() => error = 'Tell us what happened in at least 10 characters.');
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await db.from('member_reports').insert({'reported': widget.m['id'], 'category': category, 'reason': text});
      if (alsoBlock) await setBlock(context, widget.m['id'], true);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      if (e is PostgrestException && e.code == '23505') {
        toast(context, 'You have already reported this member. A moderator will review it.');
        Navigator.pop(context, false);
      } else {
        setState(() {
          error = errText(e);
          busy = false;
        });
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme, tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text('Report ${widget.m['name']}'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Only moderators can see your report.', style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final r in reportReasons) ChoiceChip(label: Text(r), selected: category == r, onSelected: (_) => setState(() => category = r)),
            ]),
            const SizedBox(height: 12),
            TextField(
              controller: why,
              minLines: 3,
              maxLines: 5,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(filled: true, border: softBorder, labelText: 'What happened?', hintText: 'Describe the problem so the moderators can act on it.'),
            ),
            SwitchListTile(contentPadding: EdgeInsets.zero, value: alsoBlock, onChanged: (v) => setState(() => alsoBlock = v), title: const Text('Also block this member')),
            if (error != null) Text(error!, style: tt.bodySmall?.copyWith(color: cs.error)),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: busy ? null : () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: busy ? null : _send, child: Text(tr(busy ? 'Please wait…' : 'Send report'))),
      ],
    );
  }
}

class ChatPage extends StatefulWidget {
  final M me;
  const ChatPage({required this.me, super.key});
  @override
  State<ChatPage> createState() => _ChatState();
}

class _ChatState extends State<ChatPage> {
  late final Future<List<dynamic>> rooms = db.from('rooms').select().order('name');
  @override
  Widget build(BuildContext context) => narrow(FutureBuilder<List<dynamic>>(
        future: rooms,
        builder: (c, s) => ListView(padding: const EdgeInsets.all(12), children: [
          Text('Rooms', style: Theme.of(c).textTheme.titleLarge),
          for (final r in (s.data ?? []))
            Padding(padding: const EdgeInsets.only(top: 10), child: Panel(pad: const EdgeInsets.symmetric(horizontal: 6), child: ListTile(leading: const CircleAvatar(child: Text('#')), title: Text(r['name']), trailing: IconButton(tooltip: 'Join voice room', icon: const Icon(Icons.headset_mic_outlined), onPressed: () => Navigator.push(c, MaterialPageRoute(builder: (_) => VoiceRoomPage(room: M.from(r))))), onTap: () => Navigator.push(c, MaterialPageRoute(builder: (_) => ConversationPage(me: widget.me, room: M.from(r))))))),
          const Padding(padding: EdgeInsets.only(top: 16), child: Text('For a private chat, open Members and tap the message icon next to someone.')),
        ]),
      ));
}

class ConversationPage extends StatefulWidget {
  final M me;
  final M? room, other;
  const ConversationPage({required this.me, this.room, this.other, super.key});
  @override
  State<ConversationPage> createState() => _ConvState();
}

class _ConvState extends State<ConversationPage> {
  final Map<String, Timer> _typing = {};
  DateTime _lastPing = DateTime.fromMillisecondsSinceEpoch(0);
  late final String _cn = widget.room != null ? 'room-${widget.room!['id']}' : 'dm-${([widget.me['id'] as String, widget.other!['id'] as String]..sort()).join('-')}';
  String _typingText() {
    final n = _typing.keys.map((k) => nameOf(k).split(' ').first).toList();
    if (widget.room == null) return 'typing…';
    return n.length == 1 ? '${n[0]} is typing…' : n.length == 2 ? '${n[0]} and ${n[1]} are typing…' : 'Several people are typing…';
  }
  void _ping() {
    final now = DateTime.now();
    if (now.difference(_lastPing).inSeconds < 2) return;
    _lastPing = now;
    try {
      ch?.sendBroadcastMessage(payload: {'user': widget.me['id']}, event: 'typing');
    } catch (_) {}
  }
  List<M> msgs = [];
  final t = TextEditingController();
  RealtimeChannel? ch;
  @override
  void initState() {
    super.initState();
    _load();
    ch = db.channel(_cn).onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'messages', callback: (_) => _load()).onBroadcast(event: 'typing', callback: (payload) {
      final p = (payload['payload'] is Map ? payload['payload'] : payload) as Map;
      final u = p['user']?.toString();
      if (u == null || u == widget.me['id'] || !mounted) return;
      setState(() {
        _typing[u]?.cancel();
        _typing[u] = Timer(const Duration(seconds: 3), () {
          if (mounted) setState(() => _typing.remove(u));
        });
      });
    }).subscribe();
  }
  @override
  void dispose() {
    if (ch != null) db.removeChannel(ch!);
    t.dispose();
    super.dispose();
  }
  Future<void> _load() async {
    final me = widget.me['id'], q = db.from('messages').select();
    final r = widget.room != null
        ? await q.eq('room_id', widget.room!['id']).order('created_at', ascending: false).limit(100)
        : await q.or('and(sender.eq.$me,recipient.eq.${widget.other!['id']}),and(sender.eq.${widget.other!['id']},recipient.eq.$me)').order('created_at', ascending: false).limit(100);
    if (mounted) setState(() => msgs = r.map((e) => M.from(e)).toList());
  }
  Future<void> _send() async {
    final s = t.text.trim();
    if (s.isEmpty) return;
    t.clear();
    try {
      await db.from('messages').insert({'body': s, if (widget.room != null) 'room_id': widget.room!['id'] else 'recipient': widget.other!['id']});
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          if (widget.other != null) ...[Avatar(widget.other!['name'], r: 16, photo: widget.other!['photo']), const SizedBox(width: 10)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.room != null ? '# ${widget.room!['name']}' : widget.other!['name']),
              if (_typing.isNotEmpty) Text(_typingText(), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.primary)),
            ]),
          ),
        ]),
      ),
      body: narrow(Column(children: [
        Expanded(
          child: msgs.isEmpty
              ? const Center(child: Text('No messages yet. Say Ram Ram.'))
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  itemCount: msgs.length,
                  itemBuilder: (_, k) {
                    final m = msgs[k], mine = m['sender'] == widget.me['id'];
                    return Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        constraints: const BoxConstraints(maxWidth: 420),
                        decoration: BoxDecoration(color: mine ? cs.primary : cs.surfaceContainerHighest, borderRadius: BorderRadius.circular(18)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          if (!mine && widget.room != null) Padding(padding: const EdgeInsets.only(bottom: 2), child: Row(mainAxisSize: MainAxisSize.min, children: [Avatar(nameOf(m['sender']), r: 10, photo: people[m['sender']]?['photo']), const SizedBox(width: 6), Text(nameOf(m['sender']), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: cs.primary))])),
                          Text(m['body'], style: TextStyle(color: mine ? cs.onPrimary : cs.onSurface)),
                        ]),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            Expanded(child: TextField(controller: t, onChanged: (_) => _ping(), onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Message', border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)), contentPadding: const EdgeInsets.symmetric(horizontal: 18)))),
            const SizedBox(width: 8),
            IconButton.filled(tooltip: 'Send', icon: const Icon(Icons.send), onPressed: _send),
          ]),
        ),
      ], ), 720),
    );
  }
}

class ProfilePage extends StatefulWidget {
  final M me;
  final void Function(M) onChanged;
  const ProfilePage({required this.me, required this.onChanged, super.key});
  @override
  State<ProfilePage> createState() => _ProfileState();
}

class _ProfileState extends State<ProfilePage> {
  Map<String, dynamic> priv = {};
  @override
  void initState() {
    super.initState();
    _loadPriv();
  }
  Future<void> _loadPriv() async {
    try {
      final r = await db.from('member_private').select().eq('id', widget.me['id']).maybeSingle();
      if (r != null && mounted) setState(() => priv = Map<String, dynamic>.from(r));
    } catch (_) {}
  }
  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    final filled = [me['gotra'], me['mobile'], me['age'], me['native_city'], me['photo'], me['bio']].where((v) => _s(v) != null).length;
    return narrow(ListView(padding: const EdgeInsets.all(14), children: [
      memberHero(context, me),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: FilledButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: Text(tr('Edit profile')),
            onPressed: () async {
              final m = await Navigator.push<M>(context, MaterialPageRoute(builder: (_) => EditProfilePage(me: me)));
              if (m != null) {
                widget.onChanged(m);
                _loadPriv();
              }
            },
          ),
        ),
        if (me['is_admin'] == true || me['is_moderator'] == true) ...[
          const SizedBox(width: 8),
          FilledButton.tonalIcon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminPage(me: me))), icon: const Icon(Icons.admin_panel_settings_outlined), label: const Text('Admin')),
        ],
      ]),
      Padding(padding: const EdgeInsets.only(top: 8), child: OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyContentPage(me: me))), icon: const Icon(Icons.video_library_outlined), label: const Text('Manage my posts, reels and stories'))),
      if (filled < 6)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Your member card is ${(filled / 6 * 100).round()}% complete', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: filled / 6, minHeight: 8, borderRadius: BorderRadius.circular(8)),
            const SizedBox(height: 6),
            const Text('Add your gotra, mobile, birthday, native place and a photo so people can find and call you.'),
          ])),
        ),
      memberSections(context, me, priv: priv),
      const SizedBox(height: 16),
      if (db.auth.currentUser?.isAnonymous ?? false)
        FilledButton.tonalIcon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EmailCodePage(link: true))), icon: const Icon(Icons.mail_outline), label: Text(tr('Save my account'))),
      TextButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlockedPage())), icon: const Icon(Icons.block), label: Text(tr('Blocked members'))),
      OutlinedButton(
        onPressed: () async {
          final anon = db.auth.currentUser?.isAnonymous ?? false;
          final msg = anon ? 'You haven’t saved your account with an email, so signing out means you can’t get this profile back. Sign out anyway?' : 'Sign out of Dhartiputra?';
          if (await confirm(context, msg)) db.auth.signOut();
        },
        child: Text(tr('Sign out')),
      ),
      TextButton(
        onPressed: () async {
          if (!await confirm(context, 'Delete your account and everything you posted? This can’t be undone.')) return;
          try {
            await db.rpc('delete_my_account');
            try {
              await db.auth.signOut();
            } catch (_) {}
          } catch (e) {
            if (mounted) toast(context, errText(e));
          }
        },
        child: Text(tr('Delete my account'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
      ),
    ]));
  }
}

class NotificationsPage extends StatefulWidget {
  final M me;
  const NotificationsPage({required this.me, super.key});
  @override
  State<NotificationsPage> createState() => _NotifState();
}

class _NotifState extends State<NotificationsPage> {
  List<M> items = [];
  bool loaded = false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final r = await db.from('notifications').select().eq('user_id', widget.me['id']).order('created_at', ascending: false).limit(50);
    if (!mounted) return;
    setState(() {
      items = r.map((e) => M.from(e)).toList();
      loaded = true;
    });
    // Items keep their "new" highlight on screen; the server copy is marked read.
    if (items.any((n) => n['read'] == false)) {
      await db.from('notifications').update({'read': true}).eq('user_id', widget.me['id']).eq('read', false);
    }
  }
  String _text(M n) => switch (n['kind']) {
        'like' => 'liked your post',
        'comment' => 'commented on your post',
        'reel_comment' => 'commented on your reel',
        'message' => 'sent you a message',
        'joined' => 'joined Dhartiputra',
        _ => 'sent you a notification',
      };
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Notifications'))),
      body: narrow(!loaded
          ? const Center(child: CircularProgressIndicator())
          : items.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Nothing yet. Likes, messages and new members will show up here.', textAlign: TextAlign.center)))
              : ListView(children: [
                  for (final n in items)
                    ListTile(
                      tileColor: n['read'] == false ? cs.primaryContainer.withOpacity(.45) : null,
                      leading: Avatar(nameOf(n['actor']), photo: people[n['actor']]?['photo']),
                      title: Text.rich(TextSpan(children: [TextSpan(text: nameOf(n['actor']), style: const TextStyle(fontWeight: FontWeight.w700)), TextSpan(text: ' ${_text(n)}')])),
                      subtitle: Text(ago(n['created_at'])),
                      onTap: () {
                        final other = people[n['actor']];
                        if (n['kind'] == 'message' && other != null) {
                          Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(me: widget.me, other: other)));
                        } else {
                          Navigator.pop(context);
                        }
                      },
                    ),
                ])),
    );
  }
}

class EditProfilePage extends StatefulWidget {
  final M me;
  const EditProfilePage({required this.me, super.key});
  @override
  State<EditProfilePage> createState() => _EditState();
}

class _EditState extends State<EditProfilePage> {
  TextEditingController c(String k) => TextEditingController(text: (widget.me[k] ?? '').toString());
  late final name = c('name'), role = c('role'), city = c('city'), bio = c('bio'), gotra = c('gotra'), mobile = c('mobile'), whatsapp = c('whatsapp'), email = c('contact_email');
  late final nAddr = c('native_address'), nCity = c('native_city'), nState = c('native_state'), wAddr = c('work_address'), wCity = c('work_city'), wState = c('work_state');
  late final tags = TextEditingController(text: ((widget.me['tags'] as List?) ?? []).join(', '));
  late String gender = (widget.me['gender'] ?? '').toString();
  String dob = '', anni = '';
  @override
  void initState() {
    super.initState();
    _loadPriv();
  }
  Future<void> _loadPriv() async {
    try {
      final r = await db.from('member_private').select().eq('id', widget.me['id']).maybeSingle();
      if (r != null && mounted) {
        setState(() {
          dob = (r['dob'] ?? '').toString();
          anni = (r['anniversary'] ?? '').toString();
        });
      }
    } catch (_) {}
  }
  Uint8List? newPhoto;
  bool busy = false;
  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (x != null) {
      newPhoto = await x.readAsBytes();
      setState(() {});
    }
  }
  Future<void> _date(bool isDob) async {
    final cur = DateTime.tryParse(isDob ? dob : anni) ?? DateTime(1990);
    final d = await showDatePicker(context: context, initialDate: cur, firstDate: DateTime(1900), lastDate: DateTime.now());
    if (d == null) return;
    final v = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    setState(() => isDob ? dob = v : anni = v);
  }
  Widget _dateField(String label, String v, bool isDob) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => _date(isDob),
          child: InputDecorator(
            decoration: InputDecoration(filled: true, border: softBorder, labelText: label, suffixIcon: v.isEmpty ? const Icon(Icons.calendar_today_outlined, size: 18) : IconButton(icon: const Icon(Icons.close, size: 18), onPressed: () => setState(() => isDob ? dob = '' : anni = ''))),
            child: Text(v.isEmpty ? ' ' : fmtDate(v)),
          ),
        ),
      );
  Widget _h(String t) => Padding(padding: const EdgeInsets.only(top: 10, bottom: 10), child: Text(t, style: display(18, color: Theme.of(context).colorScheme.primary)));
  Future<void> _save() async {
    if (name.text.trim().isEmpty) return toast(context, 'Your name can’t be empty.');
    if (email.text.trim().isNotEmpty && !email.text.contains('@')) return toast(context, 'Enter a valid email address.');
    setState(() => busy = true);
    try {
      String? url = widget.me['photo'];
      if (newPhoto != null) {
        final path = 'avatars/${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.jpg';
        await db.storage.from('media').uploadBinary(path, newPhoto!, fileOptions: const FileOptions(contentType: 'image/jpeg'));
        url = db.storage.from('media').getPublicUrl(path);
      }
      String v(TextEditingController x) => x.text.trim();
      final u = <String, dynamic>{
        'name': v(name), 'role': v(role).isEmpty ? 'Member' : v(role), 'city': v(city), 'bio': v(bio), 'photo': url,
        'tags': tags.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).take(4).toList(),
        'gender': gender.isEmpty ? null : gender,
        'gotra': v(gotra), 'mobile': v(mobile), 'whatsapp': v(whatsapp), 'contact_email': v(email),
        'native_address': v(nAddr), 'native_city': v(nCity), 'native_state': v(nState),
        'work_address': v(wAddr), 'work_city': v(wCity), 'work_state': v(wState),
      };
      await db.from('profiles').update(u).eq('id', widget.me['id']);
      await db.from('member_private').upsert({'id': widget.me['id'], 'dob': dob.isEmpty ? null : dob, 'anniversary': anni.isEmpty ? null : anni});
      final fresh = await db.from('profiles').select('age').eq('id', widget.me['id']).maybeSingle();
      if (mounted) Navigator.pop(context, M.from({...widget.me, ...u, 'age': fresh?['age']}));
    } catch (e) {
      if (mounted) {
        toast(context, errText(e));
        setState(() => busy = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Edit member card')),
        body: narrow(ListView(padding: const EdgeInsets.all(16), children: [
          Center(
            child: Column(children: [
              newPhoto != null ? CircleAvatar(radius: 52, backgroundImage: MemoryImage(newPhoto!)) : Avatar(name.text, r: 52, photo: widget.me['photo']),
              TextButton.icon(onPressed: _pick, icon: const Icon(Icons.photo_camera_outlined), label: const Text('Change photo')),
            ]),
          ),
          _h('Personal'),
          field(name, 'Full name'),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SegmentedButton<String>(
              emptySelectionAllowed: true,
              segments: const [ButtonSegment(value: 'male', label: Text('Male')), ButtonSegment(value: 'female', label: Text('Female')), ButtonSegment(value: 'other', label: Text('Other'))],
              selected: gender.isEmpty ? <String>{} : {gender},
              onSelectionChanged: (s) => setState(() => gender = s.isEmpty ? '' : s.first),
            ),
          ),
          _dateField('Date of birth (others only see your age)', dob, true),
          _dateField('Anniversary (private)', anni, false),
          field(gotra, 'Gotra'),
          field(role, 'Duty details / what you do'),
          field(bio, 'A line about you', lines: 3),
          field(tags, 'Interests, separated by commas (up to 4)'),
          _h('Contact'),
          field(email, 'Email', kb: TextInputType.emailAddress),
          field(mobile, 'Mobile', kb: TextInputType.phone),
          field(whatsapp, 'WhatsApp number', kb: TextInputType.phone),
          _h('Native place'),
          field(nAddr, 'Address', lines: 2),
          field(nCity, 'District / city'),
          field(nState, 'State'),
          _h('Where you live now and work'),
          field(city, 'Current city or village'),
          field(wAddr, 'Work address', lines: 2),
          field(wCity, 'Work district / city'),
          field(wState, 'Work state'),
          const SizedBox(height: 8),
          FilledButton(onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Save changes')),
          const SizedBox(height: 24),
        ]), 560),
      );
}

Future<String?> askText(BuildContext c, String title, {String initial = '', String ok = 'Share', bool skip = true}) {
  final t = TextEditingController(text: initial);
  return showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(controller: t, autofocus: true, maxLength: 200),
      actions: [TextButton(onPressed: () => Navigator.pop(d, skip ? '' : null), child: Text(skip ? 'Skip' : 'Cancel')), FilledButton(onPressed: () => Navigator.pop(d, t.text.trim()), child: Text(ok))],
    ),
  );
}

class CommentsSheet extends StatefulWidget {
  final dynamic postId;
  final M me;
  final bool reel;
  const CommentsSheet({required this.postId, required this.me, this.reel = false, super.key});
  @override
  State<CommentsSheet> createState() => _CommentsState();
}

class _CommentsState extends State<CommentsSheet> {
  String get _t => widget.reel ? 'reel_comments' : 'comments';
  String get _c => widget.reel ? 'reel_id' : 'post_id';
  List<M> items = [];
  final t = TextEditingController();
  RealtimeChannel? ch;
  @override
  void initState() {
    super.initState();
    _load();
    ch = db.channel('c-${widget.reel}-${widget.postId}').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: _t, filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: _c, value: widget.postId), callback: (_) => _load()).subscribe();
  }
  @override
  void dispose() {
    if (ch != null) db.removeChannel(ch!);
    t.dispose();
    super.dispose();
  }
  Future<void> _load() async {
    final r = await db.from(_t).select().eq(_c, widget.postId).order('created_at');
    if (mounted) setState(() => items = r.map((e) => M.from(e)).toList());
  }
  Future<void> _send() async {
    final b = t.text.trim();
    if (b.isEmpty) return;
    t.clear();
    try {
      await db.from(_t).insert({_c: widget.postId, 'body': b});
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .7,
          child: narrow(Column(children: [
            Text(tr('Comments'), style: Theme.of(context).textTheme.titleLarge),
            Expanded(
              child: items.isEmpty
                  ? const Center(child: Text('No comments yet. Start the conversation.'))
                  : ListView(children: [
                      for (final c in items)
                        ListTile(
                          leading: Avatar(nameOf(c['author']), r: 18, photo: people[c['author']]?['photo']),
                          title: Text(nameOf(c['author']), style: Theme.of(context).textTheme.titleSmall),
                          subtitle: Text(c['body']),
                          trailing: (c['author'] == widget.me['id'] || widget.me['is_admin'] == true || widget.me['is_moderator'] == true) ? IconButton(tooltip: 'Delete comment', icon: const Icon(Icons.delete_outline), onPressed: () => db.from(_t).delete().eq('id', c['id']).then((_) => _load())) : null,
                        ),
                    ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                Expanded(child: TextField(controller: t, onSubmitted: (_) => _send(), decoration: InputDecoration(hintText: 'Write a comment', border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)), contentPadding: const EdgeInsets.symmetric(horizontal: 18)))),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: 'Send', icon: const Icon(Icons.send), onPressed: _send),
              ]),
            ),
          ]), 560),
        ),
      );
}

class StoryViewerPage extends StatefulWidget {
  final List<M> stories;
  const StoryViewerPage({required this.stories, super.key});
  @override
  State<StoryViewerPage> createState() => _StoryState();
}

class _StoryState extends State<StoryViewerPage> {
  int i = 0;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    _arm();
  }
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }
  void _arm() {
    timer?.cancel();
    timer = Timer(const Duration(seconds: 5), _next);
  }
  void _next() {
    if (i < widget.stories.length - 1) {
      setState(() => i++);
      _arm();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }
  void _prev() {
    if (i > 0) {
      setState(() => i--);
      _arm();
    }
  }
  @override
  Widget build(BuildContext context) {
    final s = widget.stories[i], n = widget.stories.length, mine = db.auth.currentUser?.id == s['author'];
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          onTapUp: (d) => d.localPosition.dx < MediaQuery.sizeOf(context).width / 3 ? _prev() : _next(),
          child: Stack(fit: StackFit.expand, children: [
            Center(child: Image.network(s['media_url'], fit: BoxFit.contain)),
            Positioned(
              top: 8,
              left: 12,
              right: 12,
              child: Column(children: [
                Row(children: [for (var k = 0; k < n; k++) Expanded(child: Container(height: 3, margin: const EdgeInsets.symmetric(horizontal: 2), color: k <= i ? Colors.white : Colors.white38))]),
                const SizedBox(height: 8),
                Row(children: [
                  Avatar(nameOf(s['author']), r: 16, photo: people[s['author']]?['photo']),
                  const SizedBox(width: 8),
                  Text(nameOf(s['author']), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(ago(s['created_at']), style: const TextStyle(color: Colors.white70)),
                  const Spacer(),
                  if (mine) IconButton(tooltip: 'Delete story', color: Colors.white, icon: const Icon(Icons.delete_outline), onPressed: () async { await db.from('stories').delete().eq('id', s['id']); if (mounted) Navigator.pop(context); }),
                  IconButton(tooltip: 'Close', color: Colors.white, icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class ReelsPage extends StatefulWidget {
  final M me;
  const ReelsPage({required this.me, super.key});
  @override
  State<ReelsPage> createState() => _ReelsState();
}

class _ReelsState extends State<ReelsPage> {
  List<M> reels = [];
  final pc = PageController();
  int cur = 0;
  bool busy = false;
  RealtimeChannel? ch;
  @override
  void initState() {
    super.initState();
    _load();
    ch = db.channel('reels').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'reels', callback: (_) => _load()).onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'reel_likes', callback: (_) => _load()).onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'reel_comments', callback: (_) => _load()).subscribe();
  }
  @override
  void dispose() {
    if (ch != null) db.removeChannel(ch!);
    pc.dispose();
    super.dispose();
  }
  Future<void> _load() async {
    final r = await db.from('reels').select('*, reel_likes(user_id), reel_comments(count)').order('created_at', ascending: false).limit(30);
    if (mounted) setState(() => reels = r.map((e) => M.from(e)).toList());
  }
  Future<void> _create() async {
    final x = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 60));
    if (x == null || !mounted) return;
    final cap = await askText(context, 'Add a caption');
    if (cap == null) return;
    setState(() => busy = true);
    try {
      final bytes = await x.readAsBytes();
      if (bytes.length > 50 * 1024 * 1024) throw 'Videos must be under 50 MB.';
      final path = 'reels/${widget.me['id']}/${DateTime.now().millisecondsSinceEpoch}.mp4';
      await db.storage.from('media').uploadBinary(path, bytes, fileOptions: const FileOptions(contentType: 'video/mp4'));
      await db.from('reels').insert({'video_url': db.storage.from('media').getPublicUrl(path), 'caption': cap});
      if (mounted) toast(context, 'Reel shared.');
    } catch (e) {
      if (mounted) toast(context, e is String ? e : errText(e));
    }
    if (mounted) setState(() => busy = false);
  }
  @override
  Widget build(BuildContext context) => Container(
        color: Colors.black,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Stack(children: [
              reels.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No reels yet. Tap the camera to share the first one.', style: TextStyle(color: Colors.white), textAlign: TextAlign.center)))
                  : PageView.builder(controller: pc, scrollDirection: Axis.vertical, itemCount: reels.length, onPageChanged: (v) => setState(() => cur = v), itemBuilder: (_, k) => ReelItem(key: ValueKey(reels[k]['id']), reel: reels[k], me: widget.me, active: k == cur)),
              Positioned(
                top: 8,
                right: 8,
                child: Column(children: [
                  IconButton(tooltip: 'Share a reel', color: Colors.white, iconSize: 30, icon: busy ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.video_call), onPressed: busy ? null : _create),
                  IconButton(tooltip: 'Previous reel', color: Colors.white, icon: const Icon(Icons.keyboard_arrow_up), onPressed: () => pc.previousPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut)),
                  IconButton(tooltip: 'Next reel', color: Colors.white, icon: const Icon(Icons.keyboard_arrow_down), onPressed: () => pc.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

class ReelItem extends StatefulWidget {
  final M reel, me;
  final bool active;
  const ReelItem({required this.reel, required this.me, required this.active, super.key});
  @override
  State<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  late final VideoPlayerController c = VideoPlayerController.networkUrl(Uri.parse(widget.reel['video_url']));
  bool ready = false, failed = false;
  @override
  void initState() {
    super.initState();
    c.initialize().then((_) {
      c.setLooping(true);
      if (!mounted) return;
      setState(() => ready = true);
      if (widget.active) c.play();
    }).catchError((_) {
      if (mounted) setState(() => failed = true);
    });
  }
  @override
  void didUpdateWidget(ReelItem old) {
    super.didUpdateWidget(old);
    if (ready && old.active != widget.active) {
      if (widget.active) {
        c.play();
      } else {
        c.pause();
        c.seekTo(Duration.zero);
      }
    }
  }
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final r = widget.reel, likes = r['reel_likes'] as List, liked = likes.any((l) => l['user_id'] == widget.me['id']), cap = (r['caption'] ?? '').toString(), rl = r['reel_comments'] as List, rc = rl.isEmpty ? 0 : rl.first['count'], mine = r['author'] == widget.me['id'] || widget.me['is_admin'] == true || widget.me['is_moderator'] == true;
    const white = TextStyle(color: Colors.white);
    return Stack(fit: StackFit.expand, children: [
      GestureDetector(
        onTap: () => setState(() => c.value.isPlaying ? c.pause() : c.play()),
        child: failed
            ? const Center(child: Text('This video can’t be played.', style: white))
            : !ready
                ? const Center(child: CircularProgressIndicator())
                : FittedBox(fit: BoxFit.cover, clipBehavior: Clip.hardEdge, child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c))),
      ),
      const Positioned(bottom: 0, left: 0, right: 0, height: 190, child: IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Colors.black87]))))),
      Positioned(
        left: 14,
        right: 76,
        bottom: 20,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Avatar(nameOf(r['author']), r: 16, photo: people[r['author']]?['photo']), const SizedBox(width: 8), Text(nameOf(r['author']), style: white.copyWith(fontWeight: FontWeight.w700))]),
          if (cap.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(cap, style: white)),
        ]),
      ),
      Positioned(
        right: 8,
        bottom: 20,
        child: Column(children: [
          IconButton(
            iconSize: 32,
            tooltip: 'Like',
            color: liked ? Colors.redAccent : Colors.white,
            icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
            onPressed: () => liked ? db.from('reel_likes').delete().match({'reel_id': r['id'], 'user_id': widget.me['id']}) : db.from('reel_likes').insert({'reel_id': r['id']}),
          ),
          Text('${likes.length}', style: white),
          IconButton(
            iconSize: 30,
            tooltip: 'Comments',
            color: Colors.white,
            icon: const Icon(Icons.mode_comment_outlined),
            onPressed: () => showModalBottomSheet(context: context, isScrollControlled: true, showDragHandle: true, builder: (_) => CommentsSheet(postId: r['id'], me: widget.me, reel: true)),
          ),
          Text('$rc', style: white),
          if (mine)
            PopupMenuButton<String>(
              tooltip: 'More',
              icon: const Icon(Icons.more_vert, color: Colors.white),
              onSelected: (v) async {
                try {
                  if (v == 'del') {
                    if (await confirm(context, 'Delete this reel?')) await db.from('reels').delete().eq('id', r['id']);
                  } else {
                    final n = await askText(context, 'Edit caption', initial: cap, ok: 'Save', skip: false);
                    if (n != null) await db.from('reels').update({'caption': n}).eq('id', r['id']);
                  }
                } catch (e) {
                  if (mounted) toast(context, errText(e));
                }
              },
              itemBuilder: (_) => [
                if (r['author'] == widget.me['id']) const PopupMenuItem(value: 'edit', child: Text('Edit caption')),
                const PopupMenuItem(value: 'del', child: Text('Delete reel')),
              ],
            ),
        ]),
      ),
    ]);
  }
}

/// Registers this phone for push alerts. Android and iOS only; Windows uses the in-app bell.
Future<void> initPush() async {
  if (!(Platform.isAndroid || Platform.isIOS)) return;
  try {
    await Firebase.initializeApp();
    final fm = FirebaseMessaging.instance;
    await fm.requestPermission();
    Future<void> save(String? t) async {
      if (t != null && db.auth.currentUser != null) await db.rpc('register_device', params: {'p_token': t, 'p_platform': Platform.isIOS ? 'ios' : 'android'});
    }
    await save(await fm.getToken());
    fm.onTokenRefresh.listen(save);
  } catch (_) {
    // Firebase not configured yet: the app still works, just without phone push.
  }
}

class VoiceRoomPage extends StatefulWidget {
  final M room;
  const VoiceRoomPage({required this.room, super.key});
  @override
  State<VoiceRoomPage> createState() => _VoiceState();
}

class _VoiceState extends State<VoiceRoomPage> {
  final lk.Room lroom = lk.Room();
  String status = 'Connecting…';
  bool micOn = true;
  @override
  void initState() {
    super.initState();
    lroom.addListener(() {
      if (mounted) setState(() {});
    });
    _join();
  }
  Future<void> _join() async {
    try {
      final r = await db.functions.invoke('voice-token', body: {'room': widget.room['id']});
      final d = Map<String, dynamic>.from(r.data as Map);
      await lroom.connect(d['url'], d['token'], roomOptions: const lk.RoomOptions(adaptiveStream: true, dynacast: true));
      await lroom.localParticipant?.setMicrophoneEnabled(true);
      if (mounted) setState(() => status = '');
    } catch (_) {
      if (mounted) setState(() => status = 'Couldn’t join the voice room. Check your microphone permission and connection.');
    }
  }
  @override
  void dispose() {
    lroom.disconnect().whenComplete(lroom.dispose);
    super.dispose();
  }
  Future<void> _toggle() async {
    micOn = !micOn;
    await lroom.localParticipant?.setMicrophoneEnabled(micOn);
    setState(() {});
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ps = <lk.Participant>[if (lroom.localParticipant != null) lroom.localParticipant!, ...lroom.remoteParticipants.values];
    return Scaffold(
      appBar: AppBar(title: Text('Voice · ${widget.room['name']}')),
      body: narrow(Column(children: [
        Expanded(
          child: status.isNotEmpty
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(status, textAlign: TextAlign.center)))
              : ps.length <= 1
                  ? const Center(child: Text('You’re the first one here. Others can join from the Chat tab.'))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(spacing: 18, runSpacing: 18, children: [
                        for (final p in ps)
                          SizedBox(
                            width: 96,
                            child: Column(children: [
                              Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.isSpeaking ? cs.primary : Colors.transparent, width: 3)), child: Avatar(p.name.isNotEmpty ? p.name : nameOf(p.identity), r: 32, photo: people[p.identity]?['photo'])),
                              const SizedBox(height: 4),
                              Text(p.name.isNotEmpty ? p.name : nameOf(p.identity), maxLines: 1, overflow: TextOverflow.ellipsis),
                              Icon(p.isMuted ? Icons.mic_off : Icons.mic, size: 16, color: p.isMuted ? cs.outline : cs.primary),
                            ]),
                          ),
                      ]),
                    ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton.filledTonal(tooltip: micOn ? 'Mute' : 'Unmute', iconSize: 28, icon: Icon(micOn ? Icons.mic : Icons.mic_off), onPressed: status.isEmpty ? _toggle : null),
            const SizedBox(width: 16),
            FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: cs.error, foregroundColor: cs.onError), icon: const Icon(Icons.call_end), label: const Text('Leave'), onPressed: () => Navigator.pop(context)),
          ]),
        ),
      ]), 560),
    );
  }
}

String fmtWhen(String iso) {
  final d = DateTime.parse(iso).toLocal();
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${d.day} ${m[d.month - 1]} · $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
}

Future<bool> confirm(BuildContext c, String msg) async =>
    await showDialog<bool>(context: c, builder: (d) => AlertDialog(content: Text(msg), actions: [TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Confirm'))])) ?? false;

class ExplorePage extends StatefulWidget {
  final M me;
  const ExplorePage({required this.me, super.key});
  @override
  State<ExplorePage> createState() => _ExploreState();
}

class _ExploreState extends State<ExplorePage> {
  List<M> events = [], trending = [], rooms = [];
  RealtimeChannel? ch;
  @override
  void initState() {
    super.initState();
    _load();
    ch = db.channel('explore').onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'events', callback: (_) => _load()).onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'event_rsvps', callback: (_) => _load()).subscribe();
  }
  @override
  void dispose() {
    if (ch != null) db.removeChannel(ch!);
    super.dispose();
  }
  Future<void> _load() async {
    final now = DateTime.now().toUtc();
    final e = await db.from('events').select('*, event_rsvps(user_id,status)').gte('starts_at', now.toIso8601String()).order('starts_at').limit(20);
    final t = await db.from('posts').select('id, body, author, likes(user_id)').gte('created_at', now.subtract(const Duration(days: 7)).toIso8601String()).limit(60);
    final rm = await db.from('rooms').select().order('name');
    final tl = t.map((x) => M.from(x)).where((x) => (x['likes'] as List).isNotEmpty).toList()..sort((a, b) => (b['likes'] as List).length.compareTo((a['likes'] as List).length));
    if (mounted) {
      setState(() {
        events = e.map((x) => M.from(x)).toList();
        trending = tl.take(5).toList();
        rooms = rm.map((x) => M.from(x)).toList();
      });
    }
  }
  Future<void> _rsvp(M e, String s, dynamic my) async {
    try {
      if (my == s) {
        await db.from('event_rsvps').delete().match({'event_id': e['id'], 'user_id': widget.me['id']});
      } else {
        await db.from('event_rsvps').upsert({'event_id': e['id'], 'status': s}, onConflict: 'event_id,user_id');
      }
    } catch (x) {
      if (mounted) toast(context, errText(x));
    }
  }
  List<M> _suggested() {
    final mine = ((widget.me['tags'] as List?) ?? []).map((t) => t.toString().toLowerCase()).toSet();
    int score(M p) => ((p['tags'] as List?) ?? []).where((t) => mine.contains(t.toString().toLowerCase())).length + (p['gotra'] != null && p['gotra'] == widget.me['gotra'] && p['gotra'] != '' ? 2 : 0);
    final l = people.values.where((p) => p['id'] != widget.me['id'] && !blocked.contains(p['id'])).toList()..sort((a, b) => score(b).compareTo(score(a)));
    return l.take(8).toList();
  }
  Widget _h(String title, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
        child: Row(children: [Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)), if (action != null) TextButton(onPressed: onAction, child: Text(action))]),
      );
  Widget _badge(String iso) {
    final d = DateTime.parse(iso).toLocal();
    const m = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(gradient: sunrise, borderRadius: BorderRadius.circular(16)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(m[d.month - 1], style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.white70)),
        Text('${d.day}', style: display(24, color: Colors.white)),
      ]),
    );
  }
  Widget _event(M e) {
    final rs = e['event_rsvps'] as List, my = rs.where((r) => r['user_id'] == widget.me['id']).map((r) => r['status']).firstOrNull;
    final going = rs.where((r) => r['status'] == 'going').length, cs = Theme.of(context).colorScheme;
    final canDel = e['created_by'] == widget.me['id'] || widget.me['is_admin'] == true || widget.me['is_moderator'] == true;
    final place = (e['place'] ?? '').toString(), details = (e['details'] ?? '').toString();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _badge(e['starts_at']),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e['title'], style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                Row(children: [Icon(Icons.schedule, size: 15, color: cs.onSurfaceVariant), const SizedBox(width: 4), Text(fmtWhen(e['starts_at']).split(' · ').last, style: TextStyle(color: cs.onSurfaceVariant))]),
                if (place.isNotEmpty) Row(children: [Icon(Icons.place_outlined, size: 15, color: cs.onSurfaceVariant), const SizedBox(width: 4), Expanded(child: Text(place, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant)))]),
              ]),
            ),
            if (canDel) IconButton(tooltip: 'Delete event', icon: const Icon(Icons.delete_outline), onPressed: () async { await db.from('events').delete().eq('id', e['id']); _load(); }),
          ]),
          if (details.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(details)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ChoiceChip(label: Text(tr('Going')), selected: my == 'going', onSelected: (_) => _rsvp(e, 'going', my)),
            ChoiceChip(label: Text(tr('Maybe')), selected: my == 'maybe', onSelected: (_) => _rsvp(e, 'maybe', my)),
            Text('$going going · by ${nameOf(e['created_by'])}', style: Theme.of(context).textTheme.bodySmall),
          ]),
        ]),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme, sug = _suggested();
    return narrow(RefreshIndicator(
      onRefresh: _load,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
        _h(tr('Upcoming events'), action: '+ New event', onAction: () async {
          final ok = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const CreateEventPage()));
          if (ok == true) _load();
        }),
        if (events.isEmpty) const Panel(child: Text('No upcoming events yet. Be the first to plan one.')),
        for (final e in events) _event(e),
        _h(tr('Suggested for you')),
        if (sug.isEmpty) const Panel(child: Text('As more people join, you’ll see suggestions here.')),
        if (sug.isNotEmpty)
          SizedBox(
            height: 196,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final m in sug)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: SizedBox(
                    width: 158,
                    child: Panel(
                      pad: const EdgeInsets.all(12),
                      child: InkWell(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemberPage(me: widget.me, m: m))),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Avatar(m['name'], r: 30, photo: m['photo']),
                          const SizedBox(height: 8),
                          Text(m['name'], maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                          Text(subtitleOf(m), maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                          const SizedBox(height: 10),
                          SizedBox(width: double.infinity, child: FilledButton.tonal(style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(me: widget.me, other: m))), child: const Text('Message'))),
                        ]),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        _h(tr('Trending this week')),
        if (trending.isEmpty) const Panel(child: Text('The most-liked posts of the week will show up here.')),
        for (var k = 0; k < trending.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Panel(
              pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Text('${k + 1}', style: display(22, color: cs.primary)),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text((trending[k]['body'] ?? 'Photo post').toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                  Text(nameOf(trending[k]['author']), style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                ])),
                const SizedBox(width: 8),
                Icon(Icons.favorite, size: 16, color: cs.primary),
                const SizedBox(width: 4),
                Text('${(trending[k]['likes'] as List).length}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        _h(tr('Rooms')),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final r in rooms) ActionChip(avatar: Icon(Icons.tag, size: 18, color: cs.primary), label: Text(r['name']), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ConversationPage(me: widget.me, room: r))))]),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(gradient: sunrise, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${people.length} members', style: display(22, color: Colors.white)),
              const Text('Find people by gotra, city or work.', style: TextStyle(color: Colors.white)),
            ])),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFD62B1F)),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(tr('Members'))), body: MembersPage(me: widget.me)))),
              child: const Text('Browse'),
            ),
          ]),
        ),
      ]),
    ));
  }
}

class CreateEventPage extends StatefulWidget {
  const CreateEventPage({super.key});
  @override
  State<CreateEventPage> createState() => _CreateEventState();
}

class _CreateEventState extends State<CreateEventPage> {
  final title = TextEditingController(), place = TextEditingController(), details = TextEditingController();
  DateTime when = DateTime.now().add(const Duration(days: 1)).copyWith(hour: 18, minute: 0, second: 0, millisecond: 0, microsecond: 0);
  bool busy = false;
  Future<void> _date() async {
    final d = await showDatePicker(context: context, initialDate: when, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
    if (d != null) setState(() => when = DateTime(d.year, d.month, d.day, when.hour, when.minute));
  }
  Future<void> _time() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(when));
    if (t != null) setState(() => when = DateTime(when.year, when.month, when.day, t.hour, t.minute));
  }
  Future<void> _save() async {
    if (title.text.trim().isEmpty) return toast(context, 'Give your event a title.');
    if (when.isBefore(DateTime.now())) return toast(context, 'Pick a time in the future.');
    setState(() => busy = true);
    try {
      await db.from('events').insert({'title': title.text.trim(), 'place': place.text.trim(), 'details': details.text.trim(), 'starts_at': when.toUtc().toIso8601String()});
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        toast(context, errText(e));
        setState(() => busy = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New event')),
        body: narrow(ListView(padding: const EdgeInsets.all(16), children: [
          field(title, 'Event title'),
          field(place, 'Place (village, hall, link…)'),
          field(details, 'Details', lines: 3),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _date, icon: const Icon(Icons.calendar_today_outlined), label: Text(fmtWhen(when.toIso8601String()).split(' · ').first))),
            const SizedBox(width: 12),
            Expanded(child: OutlinedButton.icon(onPressed: _time, icon: const Icon(Icons.schedule), label: Text(fmtWhen(when.toIso8601String()).split(' · ').last))),
          ]),
          const SizedBox(height: 16),
          FilledButton(onPressed: busy ? null : _save, child: Text(busy ? 'Saving…' : 'Create event')),
        ]), 520),
      );
}

class AdminPage extends StatelessWidget {
  final M me;
  const AdminPage({required this.me, super.key});
  @override
  Widget build(BuildContext context) {
    final admin = me['is_admin'] == true;
    final tabs = <(String, Widget)>[
      if (admin) ('Overview', const _StatsTab()),
      ('Reports', _ReportsTab(me: me)),
      ('Content', _ContentTab(me: me)),
      ('Members', _MembersTab(me: me)),
      if (admin) ('Rooms', const _RoomsTab()),
      if (admin) ('Announce', const _AnnounceTab()),
      if (admin) ('Settings', const _SettingsTab()),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(title: Text(admin ? 'Admin panel' : 'Moderator tools'), bottom: TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [for (final x in tabs) Tab(text: x.$1)])),
        body: TabBarView(children: [for (final x in tabs) x.$2]),
      ),
    );
  }
}

class _ReportsTab extends StatefulWidget {
  final M me;
  const _ReportsTab({required this.me});
  @override
  State<_ReportsTab> createState() => _ReportsState();
}

class _ReportsState extends State<_ReportsTab> {
  List<M>? posts, members;
  bool showMembers = false;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final p = await db.from('reports').select('*, posts(id, body, author)').eq('resolved', false).order('created_at', ascending: false);
      final m = await db.from('member_reports').select().eq('resolved', false).order('created_at', ascending: false);
      final pr = await db.from('profiles').select();
      people = {for (final x in pr) x['id'] as String: M.from(x)};
      if (mounted) {
        setState(() {
          posts = p.map((e) => M.from(e)).toList();
          members = m.map((e) => M.from(e)).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          posts = posts ?? [];
          members = members ?? [];
        });
        toast(context, errText(e));
      }
    }
  }
  Future<void> _run(Future<dynamic> Function() f) async {
    try {
      await f();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  Widget _postCard(M r) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${nameOf(r['reporter'])} reported a post by ${nameOf(r['posts']?['author'])}', style: Theme.of(context).textTheme.titleSmall),
            Text('Reason: ${r['reason']}'),
            if ((r['posts']?['body'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('“${r['posts']['body']}”', maxLines: 3, overflow: TextOverflow.ellipsis)),
            const SizedBox(height: 6),
            Row(children: [
              TextButton(onPressed: () => _run(() => db.from('reports').update({'resolved': true}).eq('id', r['id'])), child: const Text('Dismiss')),
              const SizedBox(width: 8),
              FilledButton.tonal(onPressed: () => _run(() => db.from('posts').delete().eq('id', r['post_id'])), child: const Text('Delete post')),
            ]),
          ]),
        ),
      );
  Widget _memberCard(M r) {
    final target = people[r['reported']];
    final lifted = target?['suspended'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${nameOf(r['reporter'])} reported ${nameOf(r['reported'])}', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 4, children: [Tag('${r['category']}'), Tag(ago(r['created_at']))]),
          const SizedBox(height: 8),
          Text('${r['reason']}'),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            TextButton(onPressed: () => _run(() => db.from('member_reports').update({'resolved': true}).eq('id', r['id'])), child: const Text('Dismiss')),
            if (target != null) TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MemberPage(me: widget.me, m: target))), child: const Text('View member')),
            if (target != null && target['is_admin'] != true)
              FilledButton.tonal(
                onPressed: () => _run(() async {
                  await db.rpc('set_suspended', params: {'p_user': r['reported'], 'p_on': !lifted});
                  if (!lifted) await db.from('member_reports').update({'resolved': true}).eq('id', r['id']);
                }),
                child: Text(lifted ? 'Lift suspension' : 'Suspend member'),
              ),
          ]),
        ]),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (posts == null || members == null) return const Center(child: CircularProgressIndicator());
    final list = showMembers ? members! : posts!;
    return narrow(RefreshIndicator(
      onRefresh: _load,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(12), children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SegmentedButton<bool>(
            segments: [ButtonSegment(value: false, label: Text('Posts (${posts!.length})')), ButtonSegment(value: true, label: Text('Members (${members!.length})'))],
            selected: {showMembers},
            onSelectionChanged: (s) => setState(() => showMembers = s.first),
          ),
        ),
        if (list.isEmpty) const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No open reports. All clear.'))),
        for (final r in list) showMembers ? _memberCard(r) : _postCard(r),
      ]),
    ));
  }
}

class _StatsTab extends StatefulWidget {
  const _StatsTab();
  @override
  State<_StatsTab> createState() => _StatsState();
}

class _StatsState extends State<_StatsTab> {
  Map<String, dynamic>? stats;
  static const items = [
    ('Members', 'members', Icons.groups_outlined), ('Suspended', 'suspended', Icons.block), ('Posts', 'posts', Icons.article_outlined),
    ('Reels', 'reels', Icons.play_circle_outline), ('Live stories', 'stories', Icons.auto_stories_outlined), ('Comments', 'comments', Icons.mode_comment_outlined),
    ('Upcoming events', 'events', Icons.event_outlined), ('Messages', 'messages', Icons.chat_bubble_outline), ('Open reports', 'reports', Icons.flag_outlined),
  ];
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await db.rpc('admin_stats');
      if (mounted) setState(() => stats = Map<String, dynamic>.from(r as Map));
    } catch (e) {
      if (mounted) {
        setState(() => stats = {});
        toast(context, errText(e));
      }
    }
  }
  @override
  Widget build(BuildContext context) {
    if (stats == null) return const Center(child: CircularProgressIndicator());
    final cs = Theme.of(context).colorScheme;
    return narrow(RefreshIndicator(
      onRefresh: _load,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
        Text('Community at a glance', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            for (final i in items)
              Panel(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(i.$3, color: cs.primary),
                const SizedBox(height: 6),
                Text('${stats![i.$2] ?? 0}', style: display(28)),
                Text(i.$1, style: TextStyle(color: cs.onSurfaceVariant)),
              ])),
          ],
        ),
      ]),
    ));
  }
}

class ContentList extends StatefulWidget {
  final String table, authorCol;
  final String? textField, authorId;
  final M me;
  const ContentList({required this.table, required this.me, this.textField, this.authorCol = 'author', this.authorId, super.key});
  @override
  State<ContentList> createState() => _ContentListState();
}

class _ContentListState extends State<ContentList> {
  List<M>? items;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      var q = db.from(widget.table).select();
      if (widget.authorId != null) q = q.eq(widget.authorCol, widget.authorId!);
      final r = await q.order('created_at', ascending: false).limit(100);
      if (mounted) setState(() => items = r.map((e) => M.from(e)).toList());
    } catch (e) {
      if (mounted) {
        setState(() => items = []);
        toast(context, errText(e));
      }
    }
  }
  Widget _thumb(M r) {
    final cs = Theme.of(context).colorScheme;
    Widget box(Widget c) => Container(width: 48, height: 48, decoration: BoxDecoration(color: cs.primary.withOpacity(.12), borderRadius: BorderRadius.circular(12)), child: c);
    final url = r['media_url'];
    if (url != null && widget.table != 'reels') {
      return ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(url, width: 48, height: 48, fit: BoxFit.cover, errorBuilder: (_, __, ___) => box(Icon(Icons.image_outlined, color: cs.primary))));
    }
    final icon = switch (widget.table) { 'reels' => Icons.play_circle_outline, 'events' => Icons.event, 'comments' => Icons.mode_comment_outlined, _ => Icons.article_outlined };
    return box(Icon(icon, color: cs.primary));
  }
  String _label(M r) {
    final f = widget.textField;
    return (f == null ? null : _s(r[f])) ?? (widget.table == 'stories' ? 'Story photo' : widget.table == 'posts' ? 'Photo post' : 'Untitled');
  }
  Future<void> _edit(M r) async {
    final n = await askText(context, 'Edit', initial: _s(r[widget.textField!]) ?? '', ok: 'Save', skip: false);
    if (n == null) return;
    try {
      await db.from(widget.table).update({widget.textField!: n}).eq('id', r['id']);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  Future<void> _delete(M r) async {
    if (!await confirm(context, 'Delete this? This can’t be undone.')) return;
    try {
      await db.from(widget.table).delete().eq('id', r['id']);
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    if (items == null) return const Center(child: CircularProgressIndicator());
    return narrow(RefreshIndicator(
      onRefresh: _load,
      child: items!.isEmpty
          ? ListView(children: const [Padding(padding: EdgeInsets.all(40), child: Center(child: Text('Nothing here yet.')))])
          : ListView(padding: const EdgeInsets.all(12), children: [
              for (final r in items!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: _thumb(r),
                      title: Text(_label(r), maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleSmall),
                      subtitle: Text('${widget.authorId == null ? '${nameOf(r[widget.authorCol])} · ' : ''}${ago(r['created_at'])}'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (r[widget.authorCol] == widget.me['id'] && widget.textField != null && (widget.table == 'posts' || widget.table == 'reels')) IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(r)),
                        IconButton(tooltip: 'Delete', icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error), onPressed: () => _delete(r)),
                      ]),
                    ),
                  ),
                ),
            ]),
    ));
  }
}

class MyContentPage extends StatelessWidget {
  final M me;
  const MyContentPage({required this.me, super.key});
  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(title: const Text('My posts, reels & stories'), bottom: const TabBar(tabs: [Tab(text: 'Posts'), Tab(text: 'Reels'), Tab(text: 'Stories')])),
          body: TabBarView(children: [
            ContentList(table: 'posts', textField: 'body', me: me, authorId: me['id']),
            ContentList(table: 'reels', textField: 'caption', me: me, authorId: me['id']),
            ContentList(table: 'stories', me: me, authorId: me['id']),
          ]),
        ),
      );
}

class _ContentTab extends StatefulWidget {
  final M me;
  const _ContentTab({required this.me});
  @override
  State<_ContentTab> createState() => _ContentTabState();
}

class _ContentTabState extends State<_ContentTab> {
  String k = 'posts';
  static const List<(String, String, String?, String)> kinds = [
    ('posts', 'Posts', 'body', 'author'), ('reels', 'Reels', 'caption', 'author'), ('stories', 'Stories', null, 'author'),
    ('comments', 'Comments', 'body', 'author'), ('events', 'Events', 'title', 'created_by'),
  ];
  @override
  Widget build(BuildContext context) {
    final cur = kinds.firstWhere((x) => x.$1 == k);
    return Column(children: [
      SizedBox(
        height: 56,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.all(10), children: [
          for (final x in kinds) Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(x.$2), selected: k == x.$1, onSelected: (_) => setState(() => k = x.$1))),
        ]),
      ),
      Expanded(child: ContentList(key: ValueKey(k), table: cur.$1, textField: cur.$3, authorCol: cur.$4, me: widget.me)),
    ]);
  }
}

class _MembersTab extends StatefulWidget {
  final M me;
  const _MembersTab({required this.me});
  @override
  State<_MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<_MembersTab> {
  List<M>? items;
  String q = '';
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await db.from('profiles').select().order('name');
      final l = r.map((e) => M.from(e)).toList();
      people = {for (final p in l) p['id'] as String: p};
      if (mounted) setState(() => items = l);
    } catch (e) {
      if (mounted) {
        setState(() => items = []);
        toast(context, errText(e));
      }
    }
  }
  Future<void> _act(M m, String v) async {
    try {
      switch (v) {
        case 'view':
          Navigator.push(context, MaterialPageRoute(builder: (_) => MemberPage(me: widget.me, m: m)));
          return;
        case 'mod':
          await db.rpc('set_moderator', params: {'p_user': m['id'], 'p_on': m['is_moderator'] != true});
        case 'admin':
          if (!await confirm(context, m['is_admin'] == true ? 'Remove admin rights from ${m['name']}?' : 'Make ${m['name']} an admin? They will be able to manage everything.')) return;
          await db.rpc('set_admin', params: {'p_user': m['id'], 'p_on': m['is_admin'] != true});
        case 'susp':
          await db.rpc('set_suspended', params: {'p_user': m['id'], 'p_on': m['suspended'] != true});
        case 'rm':
          if (!await confirm(context, 'Remove ${m['name']} from Dhartiputra? Their posts, reels and messages will be deleted for good.')) return;
          await db.rpc('admin_delete_user', params: {'p_user': m['id']});
      }
      await _load();
      if (mounted) toast(context, 'Done.');
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    if (items == null) return const Center(child: CircularProgressIndicator());
    final admin = widget.me['is_admin'] == true, cs = Theme.of(context).colorScheme;
    final l = items!.where((m) => '${m['name']} ${m['mobile']} ${m['gotra']} ${m['native_city']}'.toLowerCase().contains(q.toLowerCase())).toList();
    return narrow(Column(children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(onChanged: (v) => setState(() => q = v), decoration: const InputDecoration(filled: true, border: softBorder, prefixIcon: Icon(Icons.search), hintText: 'Search members'))),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(padding: const EdgeInsets.fromLTRB(12, 0, 12, 12), children: [
            for (final m in l)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(m['name'], photo: m['photo']),
                    title: Text(m['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Wrap(spacing: 6, children: [
                      Text(subtitleOf(m)),
                      if (m['is_admin'] == true) const Tag('Admin') else if (m['is_moderator'] == true) const Tag('Moderator'),
                      if (m['suspended'] == true) Text('Suspended', style: TextStyle(color: cs.error, fontWeight: FontWeight.w700)),
                    ]),
                    trailing: m['id'] == widget.me['id']
                        ? null
                        : PopupMenuButton<String>(
                            onSelected: (v) => _act(m, v),
                            itemBuilder: (_) => [
                              const PopupMenuItem(value: 'view', child: Text('View member card')),
                              if (admin) PopupMenuItem(value: 'mod', child: Text(m['is_moderator'] == true ? 'Remove moderator' : 'Make moderator')),
                              if (admin) PopupMenuItem(value: 'admin', child: Text(m['is_admin'] == true ? 'Remove admin' : 'Make admin')),
                              if (m['is_admin'] != true) PopupMenuItem(value: 'susp', child: Text(m['suspended'] == true ? 'Lift suspension' : 'Suspend (read only)')),
                              if (admin) const PopupMenuItem(value: 'rm', child: Text('Remove from community')),
                            ],
                          ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    ]));
  }
}

class _RoomsTab extends StatefulWidget {
  const _RoomsTab();
  @override
  State<_RoomsTab> createState() => _RoomsTabState();
}

class _RoomsTabState extends State<_RoomsTab> {
  List<M>? items;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final r = await db.from('rooms').select().order('name');
    if (mounted) setState(() => items = r.map((e) => M.from(e)).toList());
  }
  Future<void> _run(Future<dynamic> Function() f) async {
    try {
      await f();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    if (items == null) return const Center(child: CircularProgressIndicator());
    return narrow(ListView(padding: const EdgeInsets.all(12), children: [
      Align(
        alignment: Alignment.centerLeft,
        child: FilledButton.icon(
          onPressed: () async {
            final n = await askText(context, 'New room name', ok: 'Create', skip: false);
            if (n != null && n.isNotEmpty) _run(() => db.from('rooms').insert({'name': n}));
          },
          icon: const Icon(Icons.add),
          label: const Text('New room'),
        ),
      ),
      const SizedBox(height: 8),
      for (final r in items!)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Panel(
            pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Text('#')),
              title: Text(r['name'], style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: 'Rename',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () async {
                    final n = await askText(context, 'Rename room', initial: r['name'], ok: 'Save', skip: false);
                    if (n != null && n.isNotEmpty) _run(() => db.from('rooms').update({'name': n}).eq('id', r['id']));
                  },
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                  onPressed: () async {
                    if (await confirm(context, 'Delete “${r['name']}”? Its chat messages are removed; posts stay.')) _run(() => db.from('rooms').delete().eq('id', r['id']));
                  },
                ),
              ]),
            ),
          ),
        ),
    ]));
  }
}

class _AnnounceTab extends StatefulWidget {
  const _AnnounceTab();
  @override
  State<_AnnounceTab> createState() => _AnnounceState();
}

class _AnnounceState extends State<_AnnounceTab> {
  List<M>? items;
  final text = TextEditingController();
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    final r = await db.from('announcements').select().order('created_at', ascending: false);
    if (mounted) setState(() => items = r.map((e) => M.from(e)).toList());
  }
  Future<void> _run(Future<dynamic> Function() f) async {
    try {
      await f();
      await _load();
    } catch (e) {
      if (mounted) toast(context, errText(e));
    }
  }
  @override
  Widget build(BuildContext context) {
    if (items == null) return const Center(child: CircularProgressIndicator());
    return narrow(ListView(padding: const EdgeInsets.all(12), children: [
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          TextField(controller: text, maxLines: 3, maxLength: 500, decoration: const InputDecoration(filled: true, border: softBorder, hintText: 'Write a message everyone will see at the top of Home')),
          FilledButton.icon(
            icon: const Icon(Icons.campaign_outlined),
            label: const Text('Post announcement'),
            onPressed: () {
              final b = text.text.trim();
              if (b.isEmpty) return;
              text.clear();
              _run(() => db.from('announcements').insert({'body': b}));
            },
          ),
        ]),
      ),
      const SizedBox(height: 12),
      for (final a in items!)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Panel(
            child: Row(children: [
              Expanded(child: Text(a['body'].toString())),
              Switch(value: a['active'] == true, onChanged: (v) => _run(() => db.from('announcements').update({'active': v}).eq('id', a['id']))),
              IconButton(tooltip: 'Delete', icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error), onPressed: () => _run(() => db.from('announcements').delete().eq('id', a['id']))),
            ]),
          ),
        ),
    ]));
  }
}

class _SettingsTab extends StatefulWidget {
  const _SettingsTab();
  @override
  State<_SettingsTab> createState() => _SettingsState();
}

class _SettingsState extends State<_SettingsTab> {
  bool? open;
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final r = await db.from('app_settings').select().eq('key', 'signups_open').maybeSingle();
      if (mounted) setState(() => open = r == null ? true : r['value'] != false);
    } catch (_) {
      if (mounted) setState(() => open = true);
    }
  }
  String _csv() {
    String q(dynamic v) => '"${(v ?? '').toString().replaceAll('"', '""')}"';
    final rows = <List<dynamic>>[
      ['Name', 'Gotra', 'Mobile', 'WhatsApp', 'Email', 'Native city', 'Native state', 'Current city', 'Work city', 'Role'],
      for (final p in people.values) [p['name'], p['gotra'], p['mobile'], p['whatsapp'], p['contact_email'], p['native_city'], p['native_state'], p['city'], p['work_city'], p['role']],
    ];
    return rows.map((r) => r.map(q).join(',')).join('\n');
  }
  @override
  Widget build(BuildContext context) {
    if (open == null) return const Center(child: CircularProgressIndicator());
    return narrow(ListView(padding: const EdgeInsets.all(12), children: [
      Panel(
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Allow new people to join', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Turn off to stop new profiles from being created. Current members are not affected.'),
          value: open!,
          onChanged: (v) async {
            try {
              await db.from('app_settings').upsert({'key': 'signups_open', 'value': v});
              if (mounted) setState(() => open = v);
            } catch (e) {
              if (mounted) toast(context, errText(e));
            }
          },
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Member list', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Copy everyone’s name, gotra, contact and place as a spreadsheet (CSV) to paste anywhere.'),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.copy_all_outlined),
            label: Text('Copy ${people.length} members'),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: _csv()));
              if (mounted) toast(context, 'Copied. Paste it into Excel or Google Sheets.');
            },
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Ages', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('Members show an age, never a birth date. Refresh ages after birthdays.'),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            icon: const Icon(Icons.refresh),
            label: const Text('Refresh member ages'),
            onPressed: () async {
              try {
                await db.rpc('refresh_ages');
                if (mounted) toast(context, 'Ages refreshed.');
              } catch (e) {
                if (mounted) toast(context, errText(e));
              }
            },
          ),
        ]),
      ),
    ]));
  }
}

class BlockedPage extends StatefulWidget {
  const BlockedPage({super.key});
  @override
  State<BlockedPage> createState() => _BlockedState();
}

class _BlockedState extends State<BlockedPage> {
  @override
  Widget build(BuildContext context) {
    final l = people.values.where((p) => blocked.contains(p['id'])).toList();
    return Scaffold(
      appBar: AppBar(title: Text(tr('Blocked members'))),
      body: narrow(l.isEmpty
          ? const Center(child: Text('You haven’t blocked anyone.'))
          : ListView(children: [
              for (final p in l)
                ListTile(
                  leading: Avatar(p['name'], photo: p['photo']),
                  title: Text(p['name']),
                  trailing: TextButton(
                    onPressed: () async {
                      await setBlock(context, p['id'], false);
                      setState(() {});
                    },
                    child: Text(tr('Unblock')),
                  ),
                ),
            ])),
    );
  }
}

/// link = true: attach an email to this (anonymous) account so it can be recovered.
/// link = false: sign in to an account that was saved with an email earlier.
class EmailCodePage extends StatefulWidget {
  final bool link;
  const EmailCodePage({required this.link, super.key});
  @override
  State<EmailCodePage> createState() => _EmailCodeState();
}

class _EmailCodeState extends State<EmailCodePage> {
  final email = TextEditingController(), code = TextEditingController();
  bool sent = false, busy = false;
  Future<void> _send() async {
    final e = email.text.trim();
    if (!e.contains('@')) return toast(context, 'Enter a valid email address.');
    setState(() => busy = true);
    try {
      if (widget.link) {
        await db.auth.updateUser(UserAttributes(email: e));
      } else {
        await db.auth.signInWithOtp(email: e, shouldCreateUser: false);
      }
      if (mounted) setState(() => sent = true);
    } catch (x) {
      if (mounted) toast(context, errText(x));
    }
    if (mounted) setState(() => busy = false);
  }
  Future<void> _verify() async {
    setState(() => busy = true);
    try {
      await db.auth.verifyOTP(type: widget.link ? OtpType.emailChange : OtpType.email, email: email.text.trim(), token: code.text.trim());
      if (mounted) {
        toast(context, widget.link ? 'Your account is saved to this email.' : 'Welcome back!');
        Navigator.pop(context);
      }
    } catch (x) {
      if (mounted) {
        toast(context, errText(x));
        setState(() => busy = false);
      }
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.link ? 'Save your account' : 'Sign in with email')),
        body: narrow(ListView(padding: const EdgeInsets.all(16), children: [
          Text(widget.link ? 'Add an email so you can get back into this profile on a new phone or computer. We’ll send you a 6-digit code.' : 'Enter the email you saved earlier. We’ll send you a 6-digit code.'),
          const SizedBox(height: 16),
          field(email, 'Email'),
          if (sent) field(code, '6-digit code'),
          FilledButton(onPressed: busy ? null : (sent ? _verify : _send), child: Text(sent ? 'Confirm code' : 'Send code')),
        ]), 460),
      );
}
