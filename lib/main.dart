import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';

const neon = Color(0xFFB7FF00);
const liveRed = Color(0xFFFF3030);
const bg = Color(0xFF080B08);
const panel = Color(0xFF151A14);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  try {
    final remoteConfig = FirebaseRemoteConfig.instance;
    await remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: const Duration(seconds: 10),
      minimumFetchInterval: const Duration(hours: 1),
    ));
    await remoteConfig.setDefaults(const {
      'home_announcement': '',
    });
    await remoteConfig.fetchAndActivate();
  } catch (error) {
    // The app remains usable with local defaults if Remote Config is unavailable.
    debugPrint('Remote Config initialization skipped: $error');
  }
  runApp(const GlobalSportsLiveApp());
}

class GlobalSportsLiveApp extends StatelessWidget {
  const GlobalSportsLiveApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Global Sports Live',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: bg,
          colorScheme: ColorScheme.fromSeed(
            seedColor: neon,
            brightness: Brightness.dark,
            surface: panel,
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: bg,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: panel,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: neon,
              foregroundColor: Colors.black,
              minimumSize: const Size(0, 48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ),
        home: const HomePage(),
      );
}

class MatchItem {
  MatchItem(this.id, this.data);
  final String id;
  final Map<String, dynamic> data;

  String get title => (data['title'] ?? 'Untitled match').toString();
  String get sport => (data['sport'] ?? 'Other').toString();
  String get status => (data['status'] ?? 'Upcoming').toString().trim();
  String get teamA => (data['teamA'] ?? 'Team A').toString();
  String get teamB => (data['teamB'] ?? 'Team B').toString();
  String get score => (data['score'] ?? '').toString();
  String get streamUrl => (data['streamUrl'] ?? '').toString();
  String get imageUrl => (data['imageUrl'] ?? '').toString();
  String get channel => (data['channel'] ?? '').toString();
}

class LiveIndicator extends StatefulWidget {
  const LiveIndicator({super.key});

  @override
  State<LiveIndicator> createState() => _LiveIndicatorState();
}

class _LiveIndicatorState extends State<LiveIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
    lowerBound: 0.25,
    upperBound: 1,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
        scale: Tween<double>(begin: 0.92, end: 1.08).animate(
          CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: liveRed.withOpacity(.16),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: liveRed.withOpacity(.65)),
            boxShadow: [
              BoxShadow(
                color: liveRed.withOpacity(.22),
                blurRadius: 10,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              FadeTransition(
                opacity: _pulse,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: liveRed,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'LIVE',
                style: TextStyle(
                  color: liveRed,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: .8,
                ),
              ),
            ],
          ),
        ),
      );
}

final matchesRef = FirebaseFirestore.instance.collection('matches');

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String category = 'All';
  String searchQuery = '';
  int tab = 0;
  final Set<String> favorites = {};
  StreamSubscription<RemoteConfigUpdate>? _remoteConfigSubscription;
  String remoteAnnouncement = '';
  Timer? _countdownTimer;
  DateTime _clockNow = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _clockNow = DateTime.now());
    });
    _loadRemoteAnnouncement();
    _remoteConfigSubscription = FirebaseRemoteConfig.instance.onConfigUpdated.listen((_) async {
      try {
        await FirebaseRemoteConfig.instance.activate();
        if (!mounted) return;
        setState(_loadRemoteAnnouncement);
      } catch (error) {
        debugPrint('Remote Config update failed: $error');
      }
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = SharedPreferencesAsync();
      final saved = await prefs.getStringList('favorite_match_ids') ?? <String>[];
      if (!mounted) return;
      setState(() {
        favorites
          ..clear()
          ..addAll(saved);
      });
    } catch (error) {
      debugPrint('Could not load saved matches: $error');
    }
  }

  void _loadRemoteAnnouncement() {
    remoteAnnouncement = FirebaseRemoteConfig.instance.getString('home_announcement').trim();
  }

  Future<void> _toggleFavorite(String matchId) async {
    setState(() {
      if (!favorites.add(matchId)) favorites.remove(matchId);
    });
    try {
      await SharedPreferencesAsync().setStringList('favorite_match_ids', favorites.toList());
    } catch (error) {
      debugPrint('Could not save favorite matches: $error');
    }
  }

  @override
  void dispose() {
    _remoteConfigSubscription?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.sports_soccer, color: neon, size: 27),
            SizedBox(width: 9),
            Text('GLOBAL SPORTS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
            SizedBox(width: 5),
            Text('LIVE', style: TextStyle(color: neon, fontWeight: FontWeight.w900)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Admin login',
            onPressed: _openAdminLogin,
            icon: const Icon(Icons.admin_panel_settings_outlined, color: neon),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: matchesRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Could not load matches. Check Firestore Rules and connection.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: neon));
          }
          final all = snapshot.data!.docs
              .map((d) => MatchItem(d.id, d.data()))
              .toList()
            ..sort((a, b) {
              final aTime = a.data['startAt'];
              final bTime = b.data['startAt'];
              final aDate = aTime is Timestamp ? aTime.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
              final bDate = bTime is Timestamp ? bTime.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
              return aDate.compareTo(bDate);
            });
          final filtered = all.where((m) {
            final catOk = category == 'All' || m.sport.toLowerCase() == category.toLowerCase();
            final favOk = tab != 1 || favorites.contains(m.id);
            final q = searchQuery.trim().toLowerCase();
            final searchOk = q.isEmpty || [m.title, m.teamA, m.teamB, m.sport, m.channel]
                .any((value) => value.toLowerCase().contains(q));
            return catOk && favOk && searchOk;
          }).toList();
          final live = filtered.where((m) => m.status.toLowerCase() == 'live').toList();
          final upcoming = filtered.where((m) => m.status.toLowerCase() == 'upcoming').toList();
          final finished = filtered.where((m) => m.status.toLowerCase() == 'finished').toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _hero(),
              if (remoteAnnouncement.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: neon.withOpacity(.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: neon.withOpacity(.30)),
                  ),
                  child: Text(remoteAnnouncement, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                ),
              ],
              const SizedBox(height: 22),
              _sectionTitle(tab == 1 ? 'YOUR FAVOURITES' : 'SPORTS', 'Choose your game'),
              const SizedBox(height: 12),
              TextField(
                onChanged: (value) => setState(() => searchQuery = value),
                decoration: InputDecoration(
                  hintText: 'Search matches, teams, sports or channels',
                  prefixIcon: const Icon(Icons.search, color: neon),
                  suffixIcon: searchQuery.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          onPressed: () => setState(() => searchQuery = ''),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'Cricket', 'Football', 'Tennis', 'Basketball', 'Hockey', 'Badminton', 'Volleyball', 'Rugby', 'Boxing', 'Golf'].map((c) {
                    final selected = category == c;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        onSelected: (_) => setState(() => category = c),
                        selectedColor: neon,
                        labelStyle: TextStyle(
                          color: selected ? Colors.black : Colors.white70,
                          fontWeight: FontWeight.bold,
                        ),
                        backgroundColor: panel,
                        side: BorderSide.none,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 22),
              _sectionTitle('LIVE NOW', '${live.length} matches'),
              const SizedBox(height: 12),
              if (live.isEmpty) _empty('No live matches right now'),
              ...live.map(_matchCard),
              const SizedBox(height: 20),
              _sectionTitle('UPCOMING', '${upcoming.length} matches'),
              const SizedBox(height: 12),
              if (upcoming.isEmpty) _empty('No upcoming matches yet'),
              ...upcoming.map(_matchCard),
              const SizedBox(height: 20),
              _sectionTitle('FINISHED', '${finished.length} matches'),
              const SizedBox(height: 12),
              if (finished.isEmpty) _empty('No finished matches yet'),
              ...finished.map(_matchCard),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101510),
        indicatorColor: neon.withOpacity(.18),
        selectedIndex: tab,
        onDestinationSelected: (v) => setState(() => tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: neon), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite, color: neon), label: 'Saved'),
        ],
      ),
    );
  }

  Widget _hero() => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            colors: [Color(0xFF26351A), Color(0xFF111A0D), Color(0xFF111411)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: neon.withOpacity(.25)),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('THE WORLD OF SPORTS', style: TextStyle(color: neon, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900)),
            SizedBox(height: 9),
            Text('Every game.\nOne destination.', style: TextStyle(fontSize: 28, height: 1.08, fontWeight: FontWeight.w900)),
            SizedBox(height: 10),
            Text('Live scores, fixtures and authorised streams.', style: TextStyle(color: Colors.white70)),
          ],
        ),
      );

  Widget _sectionTitle(String title, String subtitle) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: .8)),
          Text(subtitle, style: const TextStyle(color: neon, fontSize: 12)),
        ],
      );

  Widget _empty(String text) => Container(
        padding: const EdgeInsets.all(18),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(16)),
        child: Text(text, style: const TextStyle(color: Colors.white60)),
      );

  Widget _matchCard(MatchItem m) {
    final isLive = m.status.toLowerCase() == 'live';
    final startValue = m.data['startAt'];
    final startAt = startValue is Timestamp ? startValue.toDate() : null;
    final remaining = startAt == null ? null : startAt.difference(_clockNow);
    final saved = favorites.contains(m.id);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isLive ? neon.withOpacity(.25) : Colors.white10),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: m.streamUrl.isEmpty
            ? null
            : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(match: m))),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _pill(m.sport.toUpperCase()),
                  const Spacer(),
                  if (isLive) const LiveIndicator(),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => _toggleFavorite(m.id),
                    icon: Icon(saved ? Icons.favorite : Icons.favorite_border, color: saved ? neon : Colors.white54),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (m.imageUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    m.imageUrl,
                    width: double.infinity,
                    height: 150,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(m.teamA, style: const TextStyle(fontWeight: FontWeight.w700))),
                  Text(m.score.isEmpty ? 'VS' : m.score, style: const TextStyle(color: neon, fontWeight: FontWeight.w900)),
                  Expanded(child: Text(m.teamB, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700))),
                ],
              ),
              if (!isLive && m.status.toLowerCase() == 'upcoming' && startAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Starts: ${startAt.toLocal().year}-${startAt.toLocal().month.toString().padLeft(2, '0')}-${startAt.toLocal().day.toString().padLeft(2, '0')} • ${startAt.toLocal().hour.toString().padLeft(2, '0')}:${startAt.toLocal().minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  remaining == null || remaining.isNegative
                      ? 'Starting now'
                      : 'Starts in ${remaining.inHours.toString().padLeft(2, '0')}:${(remaining.inMinutes % 60).toString().padLeft(2, '0')}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(color: neon, fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ],
              if (m.channel.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Channel: ${m.channel}', style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
              if (m.streamUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(Icons.play_circle_fill, color: neon, size: 19),
                    SizedBox(width: 7),
                    Text('WATCH STREAM', style: TextStyle(color: neon, fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, {bool red = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: red ? liveRed.withOpacity(.16) : Colors.white10,
          borderRadius: BorderRadius.circular(30),
          border: red ? Border.all(color: liveRed.withOpacity(.55)) : null,
        ),
        child: Text(text, style: TextStyle(color: red ? liveRed : Colors.white70, fontSize: 10, fontWeight: FontWeight.w900)),
      );

  Future<void> _openAdminLogin() async {
    await showDialog(
      context: context,
      builder: (context) => const AdminLoginDialog(),
    );
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final allowed = await isAdmin(user.uid);
      if (!mounted) return;
      if (allowed) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminPage()));
      } else {
        await FirebaseAuth.instance.signOut();
        if (mounted) _message('এই অ্যাকাউন্টের Admin অনুমতি নেই।');
      }
    }
  }

  Future<bool> isAdmin(String uid) async {
    final doc = await FirebaseFirestore.instance.collection('admins').doc(uid).get();
    return doc.exists && ((doc.data() != null ? doc.data()!['role'] : null)?.toString().toLowerCase() == 'admin');
  }

  void _message(String s) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
}

class AdminLoginDialog extends StatefulWidget {
  const AdminLoginDialog({super.key});
  @override
  State<AdminLoginDialog> createState() => _AdminLoginDialogState();
}

class _AdminLoginDialogState extends State<AdminLoginDialog> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false;
  String? error;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    setState(() { busy = true; error = null; });
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      setState(() => error = e.message ?? e.code);
    } catch (e) {
      setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: panel,
        title: const Text('Admin Login'),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
              const SizedBox(height: 12),
              TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
              if (error != null) Padding(padding: const EdgeInsets.only(top: 10), child: Text(error!, style: const TextStyle(color: Colors.redAccent))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(onPressed: busy ? null : login, child: busy ? const CircularProgressIndicator() : const Text('Login')),
        ],
      );
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 4,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('ADMIN CONTROL', style: TextStyle(fontWeight: FontWeight.w900)),
            actions: [
              IconButton(
                tooltip: 'Sign out',
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.logout, color: neon),
              ),
            ],
            bottom: const TabBar(
              isScrollable: true,
              indicatorColor: neon,
              tabs: [
                Tab(icon: Icon(Icons.sports), text: 'Matches'),
                Tab(icon: Icon(Icons.live_tv), text: 'Channels'),
                Tab(icon: Icon(Icons.image), text: 'Banners'),
                Tab(icon: Icon(Icons.tune), text: 'Settings'),
              ],
            ),
          ),
          body: TabBarView(children: [
            const MatchAdminTab(),
            CollectionAdminTab(collection: 'channels', title: 'Channel', fields: const ['name', 'logoUrl', 'streamUrl', 'description']),
            CollectionAdminTab(collection: 'banners', title: 'Banner', fields: const ['title', 'imageUrl', 'targetUrl', 'active']),
            CollectionAdminTab(collection: 'settings', title: 'Setting', fields: const ['key', 'value', 'description']),
          ]),
        ),
      );
}

class MatchAdminTab extends StatelessWidget {
  const MatchAdminTab({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: neon,
          foregroundColor: Colors.black,
          onPressed: () => showMatchEditor(context),
          icon: const Icon(Icons.add),
          label: const Text('ADD MATCH'),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: matchesRef.snapshots(),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: neon));
            if (snap.data!.docs.isEmpty) return const Center(child: Text('No matches yet. Tap ADD MATCH.'));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: snap.data!.docs.map((doc) {
                final m = MatchItem(doc.id, doc.data());
                return Card(
                  color: panel,
                  child: ListTile(
                    title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${m.sport} • ${m.status} • ${m.teamA} vs ${m.teamB}'),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') showMatchEditor(context, item: m);
                        if (v == 'delete') deleteMatch(context, m.id);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      );
}

class CollectionAdminTab extends StatelessWidget {
  const CollectionAdminTab({super.key, required this.collection, required this.title, required this.fields});
  final String collection;
  final String title;
  final List<String> fields;

  CollectionReference<Map<String, dynamic>> get ref => FirebaseFirestore.instance.collection(collection);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: bg,
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: neon,
          foregroundColor: Colors.black,
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
          label: Text('ADD $title'.toUpperCase()),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: ref.snapshots(),
          builder: (context, snap) {
            if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
            if (!snap.hasData) return const Center(child: CircularProgressIndicator(color: neon));
            if (snap.data!.docs.isEmpty) return Center(child: Text('No ${title.toLowerCase()} items yet.'));
            return ListView(
              padding: const EdgeInsets.all(16),
              children: snap.data!.docs.map((doc) {
                final data = doc.data();
                final heading = (data['name'] ?? data['title'] ?? data['key'] ?? doc.id).toString();
                final detail = data.entries.where((e) => e.key != 'updatedAt' && e.key != 'createdAt').map((e) => '${e.key}: ${e.value}').join(' • ');
                return Card(
                  color: panel,
                  child: ListTile(
                    title: Text(heading, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(detail, maxLines: 2, overflow: TextOverflow.ellipsis),
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'edit') _edit(context, id: doc.id, initial: data);
                        if (v == 'delete') _delete(context, doc.id);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      );

  Future<void> _edit(BuildContext context, {String? id, Map<String, dynamic>? initial}) async {
    final controllers = <String, TextEditingController>{
      for (final field in fields) field: TextEditingController(text: (initial != null ? initial[field]?.toString() : null) ?? '')
    };
    bool saving = false;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setLocal) => AlertDialog(
            backgroundColor: panel,
            title: Text(id == null ? 'Add $title' : 'Edit $title'),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final field in fields) ...[
                      TextField(
                        controller: controllers[field],
                        keyboardType: field.toLowerCase().contains('url') ? TextInputType.url : TextInputType.text,
                        decoration: InputDecoration(labelText: field),
                      ),
                      const SizedBox(height: 9),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: saving ? null : () async {
                  if (controllers.values.every((c) => c.text.trim().isEmpty)) return;
                  setLocal(() => saving = true);
                  final data = <String, dynamic>{
                    for (final entry in controllers.entries)
                      entry.key: entry.key == 'active'
                          ? entry.value.text.trim().toLowerCase() == 'true'
                          : entry.value.text.trim(),
                    'updatedAt': FieldValue.serverTimestamp(),
                  };
                  try {
                    if (id == null) {
                      data['createdAt'] = FieldValue.serverTimestamp();
                      await ref.add(data);
                    } else {
                      await ref.doc(id).update(data);
                    }
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  } catch (e) {
                    setLocal(() => saving = false);
                    if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('Save failed: $e')));
                  }
                },
                child: saving ? const CircularProgressIndicator() : const Text('SAVE'),
              ),
            ],
          ),
        ),
      );
    } finally {
      for (final c in controllers.values) { c.dispose(); }
    }
  }

  Future<void> _delete(BuildContext context, String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: panel,
        title: Text('Delete $title?'),
        content: const Text('This item will be removed from the app.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await ref.doc(id).delete();
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title deleted')));
    }
  }
}

Future<void> deleteMatch(BuildContext context, String id) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: panel,
      title: const Text('Delete match?'),
      content: const Text('This match will be removed from the app.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
        ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
      ],
    ),
  );
  if (ok == true) {
    await matchesRef.doc(id).delete();
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Match deleted')));
  }
}

Future<void> showMatchEditor(BuildContext context, {MatchItem? item}) async {
  final title = TextEditingController(text: item?.title ?? '');
  final teamA = TextEditingController(text: item?.teamA == 'Team A' ? '' : item?.teamA ?? '');
  final teamB = TextEditingController(text: item?.teamB == 'Team B' ? '' : item?.teamB ?? '');
  final score = TextEditingController(text: item?.score ?? '');
  final channel = TextEditingController(text: item?.channel ?? '');
  final stream = TextEditingController(text: item?.streamUrl ?? '');
  final image = TextEditingController(text: item?.imageUrl ?? '');
  String sport = item?.sport ?? 'Cricket';
  String status = item?.status ?? 'Upcoming';
  DateTime startAt = (item?.data['startAt'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(hours: 1));
  bool saving = false;

  await showDialog(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setLocal) => AlertDialog(
        backgroundColor: panel,
        title: Text(item == null ? 'Add match' : 'Edit match'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: title, decoration: const InputDecoration(labelText: 'Match title')),
                const SizedBox(height: 9),
                TextField(controller: teamA, decoration: const InputDecoration(labelText: 'Team A')),
                const SizedBox(height: 9),
                TextField(controller: teamB, decoration: const InputDecoration(labelText: 'Team B')),
                const SizedBox(height: 9),
                TextField(controller: score, decoration: const InputDecoration(labelText: 'Score (optional)')),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: sport,
                  decoration: const InputDecoration(labelText: 'Sport'),
                  items: ['Cricket', 'Football', 'Tennis', 'Basketball', 'Hockey', 'Badminton', 'Volleyball', 'Rugby', 'Boxing', 'Golf', 'Other'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => setLocal(() => sport = v ?? sport),
                ),
                const SizedBox(height: 9),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ['Upcoming', 'Live', 'Finished'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                  onChanged: (v) => setLocal(() => status = v ?? status),
                ),
                const SizedBox(height: 9),
                TextField(controller: channel, decoration: const InputDecoration(labelText: 'Channel name (optional)')),
                const SizedBox(height: 9),
                TextField(controller: stream, decoration: const InputDecoration(labelText: 'Authorised stream URL')),
                const SizedBox(height: 9),
                TextField(controller: image, decoration: const InputDecoration(labelText: 'Image URL (optional)')),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: dialogContext,
                      initialDate: startAt,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) setLocal(() => startAt = DateTime(d.year, d.month, d.day, startAt.hour, startAt.minute));
                  },
                  icon: const Icon(Icons.calendar_month),
                  label: Text('Date: ${startAt.year}-${startAt.month.toString().padLeft(2, '0')}-${startAt.day.toString().padLeft(2, '0')}'),
                ),
                const SizedBox(height: 5),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: dialogContext,
                      initialTime: TimeOfDay.fromDateTime(startAt),
                    );
                    if (picked != null) {
                      setLocal(() => startAt = DateTime(
                        startAt.year, startAt.month, startAt.day,
                        picked.hour, picked.minute,
                      ));
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text('Time: ${startAt.hour.toString().padLeft(2, '0')}:${startAt.minute.toString().padLeft(2, '0')}'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: saving ? null : () async {
              if (title.text.trim().isEmpty || teamA.text.trim().isEmpty || teamB.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Title and both teams are required')));
                return;
              }
              setLocal(() => saving = true);
              final data = <String, dynamic>{
                'title': title.text.trim(),
                'teamA': teamA.text.trim(),
                'teamB': teamB.text.trim(),
                'score': score.text.trim(),
                'sport': sport,
                'status': status,
                'channel': channel.text.trim(),
                'streamUrl': stream.text.trim(),
                'imageUrl': image.text.trim(),
                'startAt': Timestamp.fromDate(startAt),
                'updatedAt': FieldValue.serverTimestamp(),
              };
              try {
                if (item == null) {
                  data['createdAt'] = FieldValue.serverTimestamp();
                  await matchesRef.add(data);
                } else {
                  await matchesRef.doc(item.id).update(data);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (e) {
                setLocal(() => saving = false);
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
              }
            },
            child: saving ? const CircularProgressIndicator() : const Text('SAVE'),
          ),
        ],
      ),
    ),
  );
}

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.match});
  final MatchItem match;
  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? controller;
  String? error;
  bool isFullscreen = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.networkUrl(Uri.parse(widget.match.streamUrl));
      controller = c;
      await c.initialize();
      await c.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => error = 'Stream could not be played. Check the URL and stream permission.');
    }
  }

  Future<void> _toggleFullscreen() async {
    if (isFullscreen) {
      await SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } else {
      await SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    }
    if (mounted) setState(() => isFullscreen = !isFullscreen);
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    controller?.dispose();
    super.dispose();
  }

  Widget _videoView() {
    final c = controller;
    return AspectRatio(
      aspectRatio: c != null && c.value.isInitialized ? c.value.aspectRatio : 16 / 9,
      child: Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: error != null
            ? Padding(padding: const EdgeInsets.all(16), child: Text(error!, textAlign: TextAlign.center))
            : c == null || !c.value.isInitialized
                ? const CircularProgressIndicator(color: neon)
                : Stack(
                    fit: StackFit.expand,
                    children: [
                      Center(child: VideoPlayer(c)),
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: VideoProgressIndicator(c, allowScrubbing: true),
                      ),
                      Center(
                        child: IconButton.filled(
                          onPressed: () => setState(() {
                            c.value.isPlaying ? c.pause() : c.play();
                          }),
                          icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filled(
                          tooltip: isFullscreen ? 'Exit full screen' : 'Full screen',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _toggleFullscreen,
                          icon: Icon(isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isFullscreen) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: _videoView()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.match.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _videoView(),
            const SizedBox(height: 18),
            Text(widget.match.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text('${widget.match.teamA}  ${widget.match.score.isEmpty ? 'vs' : widget.match.score}  ${widget.match.teamB}', style: const TextStyle(color: neon, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Only use streams you own or are licensed to display.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
