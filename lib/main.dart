
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const neon = Color(0xFFB7FF00);
const bg = Color(0xFF080B08);
const panel = Color(0xFF151A14);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const GlobalSportsLiveApp());
}

class GlobalSportsLiveApp extends StatelessWidget {
  const GlobalSportsLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
}

class MatchItem {
  MatchItem(this.id, this.data);

  final String id;
  final Map<String, dynamic> data;

  String get title => (data['title'] ?? 'Untitled match').toString();
  String get sport => (data['sport'] ?? 'Other').toString();
  String get status => (data['status'] ?? 'Upcoming').toString();
  String get teamA => (data['teamA'] ?? 'Team A').toString();
  String get teamB => (data['teamB'] ?? 'Team B').toString();
  String get score => (data['score'] ?? '').toString();
  String get streamUrl => (data['streamUrl'] ?? '').toString();
  String get imageUrl => (data['imageUrl'] ?? '').toString();
  String get channel => (data['channel'] ?? '').toString();
}

final matchesRef = FirebaseFirestore.instance.collection('matches');

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String category = 'All';
  int tab = 0;
  final Set<String> favorites = {};

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.sports_soccer, color: neon, size: 27),
            SizedBox(width: 9),
            Text(
              'GLOBAL SPORTS',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            SizedBox(width: 5),
            Text(
              'LIVE',
              style: TextStyle(
                color: neon,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Admin login',
            onPressed: openAdminLogin,
            icon: const Icon(
              Icons.admin_panel_settings_outlined,
              color: neon,
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: matchesRef.orderBy('startAt').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text(
                'Could not load matches. Check Firestore Rules and connection.',
              ),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: neon),
            );
          }

          final all = snapshot.data!.docs
              .map((d) => MatchItem(d.id, d.data()))
              .toList();

          final filtered = all.where((m) {
            final catOk = category == 'All' ||
                m.sport.toLowerCase() == category.toLowerCase();

            final favOk = tab != 1 || favorites.contains(m.id);

            return catOk && favOk;
          }).toList();

          final live = filtered
              .where((m) => m.status.toLowerCase() == 'live')
              .toList();

          final upcoming = filtered
              .where((m) => m.status.toLowerCase() != 'live')
              .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              _hero(),
              const SizedBox(height: 22),
              _sectionTitle(
                tab == 1 ? 'YOUR FAVOURITES' : 'SPORTS',
                'Choose your game',
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 42,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ['All', 'Cricket', 'Football', 'Tennis', 'Basketball']
                      .map((c) {
                    final selected = category == c;

                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: selected,
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => category = c);
                          }
                        },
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
              ...live.map(matchCard),
              const SizedBox(height: 20),
              _sectionTitle('UPCOMING', '${upcoming.length} matches'),
              const SizedBox(height: 12),
              if (upcoming.isEmpty) _empty('No upcoming matches yet'),
              ...upcoming.map(matchCard),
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
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: neon),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border),
            selectedIcon: Icon(Icons.favorite, color: neon),
            label: 'Saved',
          ),
        ],
      ),
    );
  }

  Widget _hero() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF26351A),
            Color(0xFF111A0D),
            Color(0xFF111411),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: neon.withOpacity(.25)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'THE WORLD OF SPORTS',
            style: TextStyle(
              color: neon,
              fontSize: 11,
              letterSpacing: 2,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 9),
          Text(
            'Every game.\nOne destination.',
            style: TextStyle(
              fontSize: 28,
              height: 1.08,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Live scores, fixtures and authorised streams.',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: .8,
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: neon, fontSize: 12),
        ),
      ],
    );
  }

  Widget _empty(String text) {
    return Container(
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white60),
      ),
    );
  }

  Widget matchCard(MatchItem m) {
    final isLive = m.status.toLowerCase() == 'live';
    final saved = favorites.contains(m.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isLive ? neon.withOpacity(.25) : Colors.white10,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: m.streamUrl.isEmpty
            ? null
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => PlayerPage(match: m),
                  ),
                );
              },
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _pill(m.sport.toUpperCase()),
                  const Spacer(),
                  if (isLive) _pill('● LIVE', green: true),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () {
                      setState(() {
                        if (saved) {
                          favorites.remove(m.id);
                        } else {
                          favorites.add(m.id);
                        }
                      });
                    },
                    icon: Icon(
                      saved ? Icons.favorite : Icons.favorite_border,
                      color: saved ? neon : Colors.white54,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                m.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      m.teamA,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    m.score.isEmpty ? 'VS' : m.score,
                    style: const TextStyle(
                      color: neon,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      m.teamB,
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              if (m.channel.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Channel: ${m.channel}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                  ),
                ),
              ],
              if (m.streamUrl.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    Icon(Icons.play_circle_fill, color: neon, size: 19),
                    SizedBox(width: 7),
                    Text(
                      'WATCH STREAM',
                      style: TextStyle(
                        color: neon,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(String text, {bool green = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: green ? neon.withOpacity(.14) : Colors.white10,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: green ? neon : Colors.white70,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Future<void> openAdminLogin() async {
    await showDialog(
      context: context,
      builder: (context) => const AdminLoginDialog(),
    );

    if (!mounted) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      try {
        final allowed = await isAdmin(user.uid);

        if (!mounted) return;

        if (allowed) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const AdminPage(),
            ),
          );
        } else {
          await FirebaseAuth.instance.signOut();

          if (mounted) {
            _message('এই অ্যাকাউন্টের Admin অনুমতি নেই।');
          }
        }
      } catch (e) {
        if (mounted) {
          _message('Admin যাচাই করা যায়নি: $e');
        }
      }
    }
  }

  Future<bool> isAdmin(String uid) async {
    final doc = await FirebaseFirestore.instance
        .collection('admins')
        .doc(uid)
        .get();

    return doc.exists &&
        (doc.data()?['role']?.toString().toLowerCase() == 'admin');
  }

  void _message(String s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(s)),
    );
  }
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
    setState(() {
      busy = true;
      error = null;
    });

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      if (mounted) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => error = e.message ?? e.code);
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: panel,
      title: const Text('Admin Login'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: password,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Password'),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  error!,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: busy ? null : login,
          child: busy
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
              : const Text('Login'),
        ),
      ],
    );
  }
}

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'ADMIN CONTROL',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await FirebaseAuth.instance.signOut();

              if (context.mounted) {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.logout, color: neon),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: neon,
        foregroundColor: Colors.black,
        onPressed: () => showMatchEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('ADD MATCH'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: matchesRef.orderBy('startAt').snapshots(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: neon),
            );
          }

          if (snap.data!.docs.isEmpty) {
            return const Center(
              child: Text('No matches yet. Tap ADD MATCH.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: snap.data!.docs.map((doc) {
              final m = MatchItem(doc.id, doc.data());

              return Card(
                color: panel,
                child: ListTile(
                  title: Text(
                    m.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${m.sport} • ${m.status} • ${m.teamA} vs ${m.teamB}',
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'edit') {
                        showMatchEditor(context, item: m);
                      }

                      if (v == 'delete') {
                        deleteMatch(context, m.id);
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text('Edit'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete'),
                      ),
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
}

Future<void> deleteMatch(BuildContext context, String id) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: panel,
      title: const Text('Delete match?'),
      content: const Text('This match will be removed from the app.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(c, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (ok == true) {
    try {
      await matchesRef.doc(id).delete();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Match deleted')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }
}

Future<void> showMatchEditor(
  BuildContext context, {
  MatchItem? item,
}) async {
  final title = TextEditingController(text: item?.title ?? '');
  final teamA = TextEditingController(
    text: item?.teamA == 'Team A' ? '' : item?.teamA ?? '',
  );
  final teamB = TextEditingController(
    text: item?.teamB == 'Team B' ? '' : item?.teamB ?? '',
  );
  final score = TextEditingController(text: item?.score ?? '');
  final channel = TextEditingController(text: item?.channel ?? '');
  final stream = TextEditingController(text: item?.streamUrl ?? '');
  final image = TextEditingController(text: item?.imageUrl ?? '');

  String sport = item?.sport ?? 'Cricket';
  String status = item?.status ?? 'Upcoming';

  DateTime startAt =
      (item?.data['startAt'] as Timestamp?)?.toDate() ??
          DateTime.now().add(const Duration(hours: 1));

  bool saving = false;

  try {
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
                  TextField(
                    controller: title,
                    decoration: const InputDecoration(
                      labelText: 'Match title',
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: teamA,
                    decoration: const InputDecoration(labelText: 'Team A'),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: teamB,
                    decoration: const InputDecoration(labelText: 'Team B'),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: score,
                    decoration: const InputDecoration(
                      labelText: 'Score (optional)',
                    ),
                  ),
                  const SizedBox(height: 9),
                  DropdownButtonFormField<String>(
                    value: sport,
                    decoration: const InputDecoration(labelText: 'Sport'),
                    items: [
                      'Cricket',
                      'Football',
                      'Tennis',
                      'Basketball',
                      'Other',
                    ].map((v) {
                      return DropdownMenuItem(
                        value: v,
                        child: Text(v),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setLocal(() => sport = v ?? sport);
                    },
                  ),
                  const SizedBox(height: 9),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: ['Upcoming', 'Live', 'Finished'].map((v) {
                      return DropdownMenuItem(
                        value: v,
                        child: Text(v),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setLocal(() => status = v ?? status);
                    },
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: channel,
                    decoration: const InputDecoration(
                      labelText: 'Channel name (optional)',
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: stream,
                    decoration: const InputDecoration(
                      labelText: 'Authorised stream URL',
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: image,
                    decoration: const InputDecoration(
                      labelText: 'Image URL (optional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: dialogContext,
                        initialDate: startAt,
                        firstDate: DateTime(2024),
                        lastDate: DateTime(2100),
                      );

                      if (d != null) {
                        setLocal(() {
                          startAt = DateTime(
                            d.year,
                            d.month,
                            d.day,
                            startAt.hour,
                            startAt.minute,
                          );
                        });
                      }
                    },
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      'Date: ${startAt.year}-'
                      '${startAt.month.toString().padLeft(2, '0')}-'
                      '${startAt.day.toString().padLeft(2, '0')}',
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Time: ${startAt.hour.toString().padLeft(2, '0')}:'
                    '${startAt.minute.toString().padLeft(2, '0')}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (title.text.trim().isEmpty ||
                          teamA.text.trim().isEmpty ||
                          teamB.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Title and both teams are required',
                            ),
                          ),
                        );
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
                          data['createdAt'] =
                              FieldValue.serverTimestamp();
                          await matchesRef.add(data);
                        } else {
                          await matchesRef.doc(item.id).update(data);
                        }

                        if (dialogContext.mounted) {
                          Navigator.pop(dialogContext);
                        }
                      } catch (e) {
                        setLocal(() => saving = false);

                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Save failed: $e')),
                          );
                        }
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                  : const Text('SAVE'),
            ),
          ],
        ),
      ),
    );
  } finally {
    title.dispose();
    teamA.dispose();
    teamB.dispose();
    score.dispose();
    channel.dispose();
    stream.dispose();
    image.dispose();
  }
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

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final c = VideoPlayerController.networkUrl(
        Uri.parse(widget.match.streamUrl),
      );

      controller = c;

      await c.initialize();
      await c.play();

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          error =
              'Stream could not be played. Check the URL and stream permission.';
        });
      }
    }
  }

  @override
  void dispose() {
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.match.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(
                color: Colors.black,
                alignment: Alignment.center,
                child: error != null
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          error!,
                          textAlign: TextAlign.center,
                        ),
                      )
                    : controller == null ||
                            !controller!.value.isInitialized
                        ? const CircularProgressIndicator(color: neon)
                        : Stack(
                            alignment: Alignment.bottomCenter,
                            children: [
                              VideoPlayer(controller!),
                              VideoProgressIndicator(
                                controller!,
                                allowScrubbing: true,
                              ),
                              Center(
                                child: IconButton.filled(
                                  onPressed: () {
                                    setState(() {
                                      if (controller!.value.isPlaying) {
                                        controller!.pause();
                                      } else {
                                        controller!.play();
                                      }
                                    });
                                  },
                                  icon: Icon(
                                    controller!.value.isPlaying
                                        ? Icons.pause
                                        : Icons.play_arrow,
                                  ),
                                ),
                              ),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.match.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.match.teamA}  '
              '${widget.match.score.isEmpty ? 'vs' : widget.match.score}  '
              '${widget.match.teamB}',
              style: const TextStyle(
                color: neon,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Only use streams you own or are licensed to display.',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
