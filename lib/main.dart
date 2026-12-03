import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const neon = Color(0xFFFF8738);
const liveRed = Color(0xFFFF3030);
const bg = Color(0xFF081321);
const panel = Color(0xFF142235);
const pipChannel = MethodChannel('global_sports_live/pip');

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

class AnnouncementTicker extends StatefulWidget {
  const AnnouncementTicker({super.key, required this.message});
  final String message;

  @override
  State<AnnouncementTicker> createState() => _AnnouncementTickerState();
}

class _AnnouncementTickerState extends State<AnnouncementTicker>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.message.length * 115).clamp(7000, 24000).toInt()),
  )..repeat();

  @override
  void didUpdateWidget(covariant AnnouncementTicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.message != widget.message) {
      _controller.duration = Duration(milliseconds: (widget.message.length * 115).clamp(7000, 24000).toInt());
      _controller
        ..reset()
        ..repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        height: 31,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: const Color(0xFF142235),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: neon.withOpacity(.8)),
        ),
        child: Row(
          children: [
            const Icon(Icons.campaign_rounded, color: neon, size: 17),
            const SizedBox(width: 8),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final painter = TextPainter(
                    text: TextSpan(text: widget.message, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                    textDirection: TextDirection.ltr,
                    maxLines: 1,
                  )..layout();
                  final textWidth = painter.width;
                  return ClipRect(
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(constraints.maxWidth - _controller.value * (constraints.maxWidth + textWidth), 0),
                        child: child,
                      ),
                      child: SizedBox(
                        width: textWidth,
                        child: Text(widget.message, maxLines: 1, softWrap: false, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
  String get teamALogoUrl => (data['teamALogoUrl'] ?? '').toString().trim();
  String get teamBLogoUrl => (data['teamBLogoUrl'] ?? '').toString().trim();
  String get score => (data['score'] ?? '').toString();
  String get streamUrl => (data['streamUrl'] ?? '').toString();
  List<Map<String, String>> get streamSources {
    final raw = data['streamSources'];
    final sources = <Map<String, String>>[];
    if (raw is List) {
      for (final item in raw) {
        if (item is Map) {
          final url = (item['url'] ?? '').toString().trim();
          final provider = (item['provider'] ?? 'Provider').toString().trim();
          if (url.isNotEmpty) {
            sources.add({'provider': provider.isEmpty ? 'Provider' : provider, 'url': url});
          }
        }
      }
    }
    if (sources.isEmpty && streamUrl.trim().isNotEmpty) {
      sources.add({'provider': channel.trim().isEmpty ? 'Primary' : channel.trim(), 'url': streamUrl.trim()});
    }
    return sources;
  }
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

class AutoTeamBadge extends StatefulWidget {
  const AutoTeamBadge({super.key, required this.team, this.manualLogoUrl = ''});
  final String team;
  final String manualLogoUrl;

  @override
  State<AutoTeamBadge> createState() => _AutoTeamBadgeState();
}

class _AutoTeamBadgeState extends State<AutoTeamBadge> {
  String? _automaticLogoUrl;
  static final Map<String, Future<String?>> _lookups = {};

  @override
  void initState() {
    super.initState();
    _resolveLogo();
  }

  @override
  void didUpdateWidget(covariant AutoTeamBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.team != widget.team || oldWidget.manualLogoUrl != widget.manualLogoUrl) {
      _automaticLogoUrl = null;
      _resolveLogo();
    }
  }

  String _cacheKey(String team) =>
      'auto_team_logo_${Uri.encodeComponent(team.trim().toLowerCase())}';

  Future<void> _resolveLogo() async {
    final team = widget.team.trim();
    if (team.isEmpty || widget.manualLogoUrl.trim().isNotEmpty) return;
    final key = _cacheKey(team);
    try {
      final prefs = SharedPreferencesAsync();
      final cachedAt = await prefs.getInt('${key}_time') ?? 0;
      final cached = await prefs.getString(key);
      final age = DateTime.now().millisecondsSinceEpoch - cachedAt;
      final cacheDuration = cached?.isNotEmpty == true
          ? const Duration(days: 30)
          : const Duration(days: 1);
      if (cachedAt > 0 && age < cacheDuration.inMilliseconds) {
        if (mounted && cached != null && cached.isNotEmpty) {
          setState(() => _automaticLogoUrl = cached);
        }
        return;
      }
      final future = _lookups.putIfAbsent(team.toLowerCase(), () => _searchCommons(team));
      final url = await future;
      _lookups.remove(team.toLowerCase());
      await prefs.setString(key, url ?? '');
      await prefs.setInt('${key}_time', DateTime.now().millisecondsSinceEpoch);
      if (mounted && url != null && url.isNotEmpty) {
        setState(() => _automaticLogoUrl = url);
      }
    } catch (error) {
      debugPrint('Automatic team logo lookup failed for "$team": $error');
    }
  }

  Future<String?> _searchCommons(String team) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);
    try {
      final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
        'action': 'query',
        'generator': 'search',
        'gsrsearch': '"$team" logo',
        'gsrnamespace': '6',
        'gsrlimit': '12',
        'prop': 'imageinfo',
        'iiprop': 'url',
        'iiurlwidth': '160',
        'format': 'json',
      });
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 8));
      request.headers.set(HttpHeaders.userAgentHeader, 'GlobalSportsLive/1.0 (team badge lookup)');
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != HttpStatus.ok) return null;
      final body = await response.transform(utf8.decoder).join().timeout(const Duration(seconds: 8));
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final query = decoded['query'];
      if (query is! Map) return null;
      final pages = query['pages'];
      if (pages is! Map) return null;

      const ignored = {'fc', 'cf', 'afc', 'sc', 'club', 'football', 'soccer', 'team', 'national', 'cricket', 'basketball', 'logo'};
      final wanted = team.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
          .split(RegExp(r'\s+'))
          .where((word) => word.length > 1 && !ignored.contains(word))
          .toSet();
      if (wanted.isEmpty) return null;

      final candidates = <Map<String, dynamic>>[];
      for (final rawPage in pages.values) {
        if (rawPage is! Map) continue;
        final page = Map<String, dynamic>.from(rawPage);
        final title = (page['title'] ?? '').toString().toLowerCase()
            .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
        final titleWords = title.split(RegExp(r'\s+')).toSet();
        final isBadgeArtwork = titleWords.any(
          {'logo', 'crest', 'badge', 'emblem', 'arms'}.contains,
        );
        if (!wanted.every(titleWords.contains) || !isBadgeArtwork) continue;
        final imageInfo = page['imageinfo'];
        if (imageInfo is List && imageInfo.isNotEmpty && imageInfo.first is Map) {
          candidates.add(Map<String, dynamic>.from(imageInfo.first));
        }
      }
      if (candidates.isEmpty) return null;
      final info = candidates.first;
      final thumb = (info['thumburl'] ?? '').toString();
      final original = (info['url'] ?? '').toString();
      final selected = thumb.isNotEmpty ? thumb : original;
      final parsed = Uri.tryParse(selected);
      if (parsed == null || parsed.scheme != 'https') return null;
      return selected;
    } catch (error) {
      debugPrint('Wikimedia Commons lookup error: $error');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final team = widget.team.trim();
    final initials = team.isEmpty
        ? '?'
        : team.split(RegExp(r'\s+')).take(2)
            .map((part) => part.isNotEmpty ? part[0] : '').join().toUpperCase();
    final manual = widget.manualLogoUrl.trim();
    final imageUrl = manual.isNotEmpty ? manual : (_automaticLogoUrl ?? '');
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF253449),
        border: Border.all(color: Colors.white24, width: 2),
      ),
      child: imageUrl.isEmpty
          ? Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14))
          : ClipOval(
              child: Image.network(
                imageUrl,
                width: 34,
                height: 34,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Center(
                  child: Text(initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                ),
              ),
            ),
    );
  }
}

class _HomePageState extends State<HomePage> {
  String category = 'All';
  String statusFilter = 'All';
  String searchQuery = '';
  bool showSearchBox = false;
  bool _menuOpen = false;
  bool showFavoritesOnly = false;
  final Set<String> favorites = {};
  StreamSubscription<RemoteConfigUpdate>? _remoteConfigSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _settingsSubscription;
  String remoteAnnouncement = '';
  bool _hasFirestoreAnnouncementSetting = false;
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
    _settingsSubscription = FirebaseFirestore.instance.collection('settings')
        .where('key', isEqualTo: 'home_announcement').snapshots().listen((snapshot) {
      if (!mounted) return;
      final value = snapshot.docs.isEmpty ? '' : (snapshot.docs.first.data()['value'] ?? '').toString().trim();
      _hasFirestoreAnnouncementSetting = snapshot.docs.isNotEmpty;
      setState(() => remoteAnnouncement = snapshot.docs.isEmpty ? FirebaseRemoteConfig.instance.getString('home_announcement').trim() : value);
    }, onError: (error) => debugPrint('Announcement settings listener failed: $error'));
    _remoteConfigSubscription = FirebaseRemoteConfig.instance.onConfigUpdated.listen((_) async {
      try {
        await FirebaseRemoteConfig.instance.activate();
        if (!mounted || _hasFirestoreAnnouncementSetting) return;
        setState(_loadRemoteAnnouncement);
      } catch (error) {
        debugPrint('Remote Config update failed: $error');
      }
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final saved = await SharedPreferencesAsync().getStringList('favorite_match_ids') ?? <String>[];
      if (!mounted) return;
      setState(() => favorites..clear()..addAll(saved));
    } catch (error) {
      debugPrint('Could not load saved matches: $error');
    }
  }

  Future<void> _toggleFavorite(String matchId) async {
    setState(() {
      if (!favorites.add(matchId)) favorites.remove(matchId);
    });
    try {
      await SharedPreferencesAsync().setStringList('favorite_match_ids', favorites.toList());
    } catch (error) {
      debugPrint('Could not save favorites: $error');
    }
  }

  void _loadRemoteAnnouncement() {
    remoteAnnouncement = FirebaseRemoteConfig.instance.getString('home_announcement').trim();
  }

  Future<String> _settingValue(String key) async {
    final result = await FirebaseFirestore.instance.collection('settings')
        .where('key', isEqualTo: key).limit(1).get();
    if (result.docs.isEmpty) return '';
    return (result.docs.first.data()['value'] ?? '').toString().trim();
  }

  Future<void> _showAdminText(String key, String title) async {
    try {
      final value = await _settingValue(key);
      if (!mounted) return;
      if (value.isEmpty) {
        _message('Admin Panel-এর Settings-এ $key যোগ করা হয়নি।');
        return;
      }
      await _showAppInfo(title, value);
    } catch (error) {
      if (mounted) _message('তথ্য লোড করা যায়নি: $error');
    }
  }

  Future<void> _openAdminUrl(String key, String label) async {
    try {
      final value = await _settingValue(key);
      final uri = Uri.tryParse(value);
      if (uri == null || !uri.hasScheme || !['https', 'http', 'mailto', 'tel'].contains(uri.scheme)) {
        if (mounted) _message('Admin Panel-এর Settings-এ বৈধ $label লিংক যোগ করুন।');
        return;
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _message('$label লিংক খোলা যায়নি।');
    } catch (error) {
      if (mounted) _message('$label লিংক খোলা যায়নি: $error');
    }
  }

  Future<void> _openContact() async {
    final url = await _settingValue('contactUrl');
    if (url.isNotEmpty) {
      await _openAdminUrl('contactUrl', 'Contact');
    } else {
      await _showAdminText('contactInfo', 'Contact Us');
    }
  }

  Future<void> _shareApp() async {
    try {
      final link = await _settingValue('shareUrl');
      final textToShare = link.isEmpty
          ? 'Global Sports Live অ্যাপটি দেখুন।'
          : 'Global Sports Live অ্যাপটি ডাউনলোড করুন: $link';
      await SharePlus.instance.share(ShareParams(text: textToShare));
    } catch (error) {
      if (mounted) _message('শেয়ার করা যায়নি: $error');
    }
  }

  bool _refreshing = false;

  Future<void> _refreshMatches() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await matchesRef.get(const GetOptions(source: Source.server));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Matches refreshed')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Refresh failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  void dispose() {
    _remoteConfigSubscription?.cancel();
    _settingsSubscription?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
  }


  Widget _homeSport(String name, IconData icon) {
    final selected = category == name;
    return GestureDetector(
      onTap: () => setState(() => category = name),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? neon.withOpacity(.2) : const Color(0xFF1B293A),
                border: Border.all(
                  color: selected ? neon : Colors.white12,
                  width: selected ? 2 : 1,
                ),
              ),
              child: Icon(icon, color: selected ? neon : Colors.white70, size: 18),
            ),
            const SizedBox(height: 2),
            Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: selected ? neon : Colors.white70, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }

  Widget _homeFeedMessage(String message, {required IconData icon}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: neon, size: 34),
              const SizedBox(height: 10),
              Text(message, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.45)),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildHomeWhileMatchesLoad(Widget message) {
    const sports = ['All', 'Cricket', 'Football', 'Tennis', 'Basketball', 'Hockey', 'Badminton', 'Volleyball'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
      children: [
        if (remoteAnnouncement.isNotEmpty) ...[
          AnnouncementTicker(message: remoteAnnouncement),
          const SizedBox(height: 12),
        ],
        const Text('SPORTS', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1)),
        const SizedBox(height: 7),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: sports.map((sport) => ChoiceChip(
            label: Text(sport),
            selected: category == sport,
            selectedColor: neon.withOpacity(.22),
            onSelected: (_) => setState(() => category = sport),
          )).toList(),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 7,
          children: ['All', 'Live', 'Upcoming', 'Finished'].map((status) => ChoiceChip(
            label: Text(status),
            selected: statusFilter == status,
            selectedColor: neon.withOpacity(.22),
            onSelected: (_) => setState(() => statusFilter = status),
          )).toList(),
        ),
        if (showSearchBox) ...[
          const SizedBox(height: 10),
          TextField(
            autofocus: true,
            onChanged: (value) => setState(() => searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search matches and teams',
              prefixIcon: const Icon(Icons.search, color: neon),
              suffixIcon: IconButton(
                onPressed: () => setState(() { searchQuery = ''; showSearchBox = false; }),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ],
        const SizedBox(height: 18),
        message,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _menuOpen ? null : AppBar(
        toolbarHeight: 50,
        leading: IconButton(
          tooltip: 'Open menu',
          onPressed: () => setState(() => _menuOpen = !_menuOpen),
          icon: const Icon(Icons.menu_rounded, color: Colors.white),
        ),
        title: GestureDetector(
          onLongPress: _openAdminLogin,
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.sports_soccer, color: neon, size: 25),
              SizedBox(width: 8),
              Text('GLOBAL SPORTS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
              SizedBox(width: 4),
              Text('LIVE', style: TextStyle(color: neon, fontWeight: FontWeight.w900)),
            ],
          ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: showFavoritesOnly ? 'Show all matches' : 'Show favorite matches',
            onPressed: () => setState(() => showFavoritesOnly = !showFavoritesOnly),
            icon: Icon(showFavoritesOnly ? Icons.star : Icons.star_border_rounded, color: showFavoritesOnly ? neon : Colors.white),
          ),
          IconButton(
            tooltip: 'Refresh matches',
            onPressed: _refreshing ? null : _refreshMatches,
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: neon),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Search matches',
            onPressed: () => setState(() => showSearchBox = !showSearchBox),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (event) {
                if (_menuOpen && event.localPosition.dx > 286) {
                  setState(() => _menuOpen = false);
                }
              },
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 7),
                    child: AnnouncementTicker(
                      message: remoteAnnouncement.isNotEmpty
                          ? remoteAnnouncement
                          : 'WELCOME TO GLOBAL SPORTS LIVE  •  LIVE SPORTS UPDATES',
                    ),
                  ),
                  SizedBox(
                    height: 60,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      children: [
                        _homeSport('All', Icons.apps_rounded),
                        _homeSport('Cricket', Icons.sports_cricket_rounded),
                        _homeSport('Football', Icons.sports_soccer_rounded),
                        _homeSport('Tennis', Icons.sports_tennis_rounded),
                        _homeSport('Basketball', Icons.sports_basketball_rounded),
                        _homeSport('Hockey', Icons.sports_hockey_rounded),
                        _homeSport('Badminton', Icons.sports_tennis_rounded),
                        _homeSport('Volleyball', Icons.sports_volleyball_rounded),
                        _homeSport('Rugby', Icons.sports_rugby_rounded),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: 42,
                    child: ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      scrollDirection: Axis.horizontal,
                      children: ['All', 'Live', 'Upcoming', 'Finished'].map((value) {
                        final selected = statusFilter == value;
                        final color = value == 'Live' ? liveRed : neon;
                        return Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(value),
                            selected: selected,
                            onSelected: (_) => setState(() => statusFilter = value),
                            selectedColor: color.withOpacity(.2),
                            backgroundColor: panel,
                            side: BorderSide(color: selected ? color : Colors.white24),
                            labelStyle: TextStyle(
                              color: selected ? color : Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (showSearchBox)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                      child: TextField(
                        autofocus: true,
                        onChanged: (value) => setState(() => searchQuery = value),
                        decoration: InputDecoration(
                          hintText: 'Search matches and teams',
                          prefixIcon: const Icon(Icons.search, color: neon),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() {
                              searchQuery = '';
                              showSearchBox = false;
                            }),
                            icon: const Icon(Icons.close),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: matchesRef.snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _homeFeedMessage(
                            'ম্যাচ লোড করা যাচ্ছে না। ইন্টারনেট সংযোগ বা Firestore অনুমতি পরীক্ষা করুন।',
                            icon: Icons.cloud_off_rounded,
                          );
                        }
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(color: neon),
                          );
                        }
                        try {
                          final all = snapshot.data!.docs
                              .map((doc) => MatchItem(doc.id, doc.data()))
                              .toList()
                            ..sort((a, b) {
                              final aValue = a.data['startAt'];
                              final bValue = b.data['startAt'];
                              final aDate = aValue is Timestamp
                                  ? aValue.toDate()
                                  : DateTime.fromMillisecondsSinceEpoch(0);
                              final bDate = bValue is Timestamp
                                  ? bValue.toDate()
                                  : DateTime.fromMillisecondsSinceEpoch(0);
                              return aDate.compareTo(bDate);
                            });
                          final query = searchQuery.trim().toLowerCase();
                          final filtered = all.where((match) {
                            final categoryOk = category == 'All' ||
                                match.sport.toLowerCase() == category.toLowerCase();
                            final favoriteOk = !showFavoritesOnly ||
                                favorites.contains(match.id);
                            final searchOk = query.isEmpty ||
                                [match.title, match.teamA, match.teamB, match.sport, match.channel]
                                    .any((value) => value.toLowerCase().contains(query));
                            final statusOk = statusFilter == 'All' ||
                                match.status.toLowerCase() == statusFilter.toLowerCase();
                            return categoryOk && favoriteOk && searchOk && statusOk;
                          }).toList();

                          final live = filtered.where((m) => m.status.toLowerCase() == 'live').toList();
                          final upcoming = filtered.where((m) => m.status.toLowerCase() == 'upcoming').toList();
                          final finished = filtered.where((m) => m.status.toLowerCase() == 'finished').toList();
                          final sections = <Widget>[];

                          if (statusFilter == 'All' || statusFilter == 'Live') {
                            sections.add(_sectionTitle('LIVE NOW', '${live.length} matches'));
                            sections.add(const SizedBox(height: 6));
                            if (live.isEmpty) {
                              sections.add(_empty('No live matches right now'));
                            } else {
                              sections.addAll(live.map(_matchCard));
                            }
                          }
                          if (statusFilter == 'All' || statusFilter == 'Upcoming') {
                            sections.add(const SizedBox(height: 7));
                            sections.add(_sectionTitle('UPCOMING', '${upcoming.length} matches'));
                            sections.add(const SizedBox(height: 6));
                            if (upcoming.isEmpty) {
                              sections.add(_empty('No upcoming matches yet'));
                            } else {
                              sections.addAll(upcoming.map(_matchCard));
                            }
                          }
                          if (statusFilter == 'All' || statusFilter == 'Finished') {
                            if (finished.isNotEmpty || statusFilter == 'Finished') {
                              sections.add(const SizedBox(height: 7));
                              sections.add(_sectionTitle('RECENT / FINISHED', '${finished.length} matches'));
                              sections.add(const SizedBox(height: 6));
                              if (finished.isEmpty) {
                                sections.add(_empty('No finished matches yet'));
                              } else {
                                sections.addAll(finished.map(_matchCard));
                              }
                            }
                          }
                          if (filtered.isEmpty && (showFavoritesOnly || query.isNotEmpty || category != 'All')) {
                            sections
                              ..clear()
                              ..add(_homeFeedMessage(
                                showFavoritesOnly
                                    ? 'No favorite matches yet. Tap the star on a match to save it.'
                                    : 'No matches found for this selection.',
                                icon: Icons.search_off_rounded,
                              ));
                          }
                          return ListView(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                            children: sections,
                          );
                        } catch (error, stack) {
                          debugPrint('Home match feed rendering failed: $error\n$stack');
                          return _homeFeedMessage(
                            'ম্যাচের তথ্য দেখাতে সমস্যা হয়েছে। Admin Panel-এর ম্যাচের তথ্য যাচাই করুন।',
                            icon: Icons.warning_amber_rounded,
                          );
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_menuOpen) Positioned.fill(
            child: Material(
              color: const Color(0xFF101D2C),
              elevation: 16,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 24, 12, 20),
                      child: Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: neon.withOpacity(.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: neon.withOpacity(.7)),
                            ),
                            child: const Icon(Icons.sports_soccer, color: neon, size: 27),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('GLOBAL SPORTS', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5)),
                                Text('LIVE', style: TextStyle(color: neon, fontWeight: FontWeight.w900, fontSize: 11)),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Close menu',
                            onPressed: () => setState(() => _menuOpen = false),
                            icon: const Icon(Icons.close, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        children: [
                          _drawerItem(Icons.sensors, 'Live Matches', () {
                            setState(() { statusFilter = 'Live'; category = 'All'; _menuOpen = false; });
                          }),
                          _drawerItem(Icons.calendar_month_outlined, 'Upcoming Matches', () {
                            setState(() { statusFilter = 'Upcoming'; category = 'All'; _menuOpen = false; });
                          }),
                          _drawerItem(Icons.sports_cricket, 'Cricket Score', () {
                            setState(() { category = 'Cricket'; statusFilter = 'All'; _menuOpen = false; });
                          }),
                          _drawerItem(Icons.sports_soccer, 'Football Score', () {
                            setState(() { category = 'Football'; statusFilter = 'All'; _menuOpen = false; });
                          }),
                          _drawerItem(Icons.picture_in_picture_alt, 'Floating Player', () {
                            setState(() => _menuOpen = false);
                            _message('ভিডিও চালুর পর প্লেয়ারের Picture-in-Picture আইকন চাপুন।');
                          }),
                          _drawerItem(Icons.grid_view_rounded, 'Multi-view (up to 4)', () {
                            setState(() => _menuOpen = false);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => const MultiViewPage()));
                          }),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Divider(color: Colors.white12, height: 1),
                          ),
                          _drawerItem(Icons.settings_outlined, 'Settings', () {
                            setState(() => _menuOpen = false);
                            _showAppInfo('Settings', 'প্লেয়ারের বেসিক নিয়ন্ত্রণ ভিডিও চালানোর স্ক্রিনে পাওয়া যাবে। অন্যান্য সেটিংস পরবর্তী ধাপে যুক্ত হবে।');
                          }),
                          _drawerItem(Icons.send_rounded, 'Telegram', () {
                            setState(() => _menuOpen = false);
                            _openAdminUrl('telegramUrl', 'Telegram');
                          }),
                          _drawerItem(Icons.support_agent, 'Contact Us', () {
                            setState(() => _menuOpen = false);
                            _openContact();
                          }),
                          _drawerItem(Icons.share_outlined, 'Share App', () {
                            setState(() => _menuOpen = false);
                            _shareApp();
                          }),
                          _drawerItem(Icons.system_update_alt, 'Update App', () {
                            setState(() => _menuOpen = false);
                            _openAdminUrl('updateUrl', 'Update');
                          }),
                          _drawerItem(Icons.info_outline, 'About Us', () {
                            setState(() => _menuOpen = false);
                            _showAdminText('about', 'About Us');
                          }),
                          _drawerItem(Icons.copyright_rounded, 'Copyright', () {
                            setState(() => _menuOpen = false);
                            _showAdminText('copyright', 'Copyright');
                          }),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('Global Sports Live', textAlign: TextAlign.center, style: TextStyle(color: Colors.white38, fontSize: 11)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _menuOpen ? null : SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 5),
          child: Center(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CountryCategoriesPage())),
              icon: const Icon(Icons.public, size: 17),
              label: const Text('Categories'),
              style: OutlinedButton.styleFrom(
                foregroundColor: neon,
                side: BorderSide(color: neon.withOpacity(.65)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
                minimumSize: const Size(0, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18),
      leading: Icon(icon, color: Colors.white70, size: 21),
      title: Text(label, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
      onTap: onTap,
    );
  }

  Future<void> _showAppInfo(String title, String message) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: panel,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ঠিক আছে', style: TextStyle(color: neon)),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String value, int count) {
    final selected = statusFilter == value;
    final color = value == 'Live' ? liveRed : neon;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: OutlinedButton(
        onPressed: () => setState(() => statusFilter = value),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 30),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
          backgroundColor: selected ? color.withOpacity(.18) : Colors.transparent,
          foregroundColor: selected ? color : Colors.white70,
          side: BorderSide(color: selected ? color : Colors.white24, width: selected ? 1.4 : 1),
          shape: const StadiumBorder(),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
        ),
        child: Text('$value ($count)', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
      ),
    );
  }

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

  Widget _teamBadge(String team, {String logoUrl = ''}) =>
      AutoTeamBadge(team: team, manualLogoUrl: logoUrl);

  Widget _matchCard(MatchItem m) {
    final isLive = m.status.toLowerCase() == 'live';
    final isUpcoming = m.status.toLowerCase() == 'upcoming';
    final isFinished = m.status.toLowerCase() == 'finished';
    final startValue = m.data['startAt'];
    final startAt = startValue is Timestamp ? startValue.toDate().toLocal() : null;
    final remaining = startAt == null ? Duration.zero : startAt.difference(_clockNow);
    final saved = favorites.contains(m.id);
    final timeLabel = startAt == null ? '' : TimeOfDay.fromDateTime(startAt).format(context);
    final dateLabel = startAt == null
        ? ''
        : '${startAt.day.toString().padLeft(2, '0')}/${startAt.month.toString().padLeft(2, '0')}/${startAt.year}';
    final finishedValue = m.data['finishedAt'];
    final updatedValue = m.data['updatedAt'];
    final timerEnd = isFinished
        ? (finishedValue is Timestamp
            ? finishedValue.toDate().toLocal()
            : updatedValue is Timestamp
                ? updatedValue.toDate().toLocal()
                : startAt ?? _clockNow)
        : _clockNow;
    final elapsed = startAt == null ? Duration.zero : timerEnd.difference(startAt);
    final liveElapsed = elapsed.isNegative ? Duration.zero : elapsed;
    final elapsedLabel = '${liveElapsed.inHours.toString().padLeft(2, '0')}:${(liveElapsed.inMinutes % 60).toString().padLeft(2, '0')}:${(liveElapsed.inSeconds % 60).toString().padLeft(2, '0')}';
    final countdown = remaining.isNegative
        ? 'Starting now'
        : 'Starts in ${remaining.inHours.toString().padLeft(2, '0')}:${(remaining.inMinutes % 60).toString().padLeft(2, '0')}:${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';
    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B2A3B), Color(0xFF111D2B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isLive ? liveRed.withOpacity(.85) : const Color(0xFFFF8738).withOpacity(.75), width: 1.2),
        boxShadow: [
          BoxShadow(color: (isLive ? liveRed : const Color(0xFFFF8738)).withOpacity(.08), blurRadius: 12, spreadRadius: 1),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: m.streamUrl.isEmpty
            ? null
            : () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(match: m))),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 5, 6, 6),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(m.title.toUpperCase(), textAlign: TextAlign.center,
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: .5)),
                  ),
                  InkWell(
                    onTap: () => _toggleFavorite(m.id),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(saved ? Icons.star : Icons.star_border, color: saved ? neon : Colors.white54, size: 17),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _teamBadge(m.teamA, logoUrl: m.teamALogoUrl),
                        const SizedBox(height: 3),
                        Text(m.teamA, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 94,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isLive) ...[
                          const LiveIndicator(),
                          if (m.score.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(m.score, textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                          if (startAt != null) ...[
                            const SizedBox(height: 2),
                            Text(elapsedLabel, textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                          ],
                        ] else if (isUpcoming && startAt != null) ...[
                          Text(timeLabel, textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFF55C9FF), fontSize: 17, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 1),
                          Text(dateLabel, textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white60, fontSize: 10)),
                          const SizedBox(height: 3),
                          Text(countdown, textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 10)),
                        ] else ...[
                          Text(m.score.isEmpty ? (isFinished ? 'FINISHED' : 'VS') : m.score, textAlign: TextAlign.center,
                            style: const TextStyle(color: neon, fontWeight: FontWeight.w900, fontSize: 11)),
                          if (startAt != null) ...[
                            const SizedBox(height: 2),
                            Text(timeLabel, style: const TextStyle(color: Colors.white70, fontSize: 10)),
                            Text(dateLabel, style: const TextStyle(color: Colors.white38, fontSize: 9)),
                            if (isFinished) Text(elapsedLabel, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                          ],
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _teamBadge(m.teamB, logoUrl: m.teamBLogoUrl),
                        const SizedBox(height: 3),
                        Text(m.teamB, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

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

class MultiViewPage extends StatelessWidget {
  const MultiViewPage({super.key, this.primaryMatch});
  final MatchItem? primaryMatch;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Multi-view')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: matchesRef.where('status', isEqualTo: 'Live').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('লাইভ ম্যাচ লোড করা যায়নি।'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: neon));
          }
          final available = snapshot.data!.docs
              .map((doc) => MatchItem(doc.id, doc.data()))
              .where((match) => match.streamSources.isNotEmpty)
              .toList();
          final liveMatches = <MatchItem>[];
          if (primaryMatch != null && primaryMatch!.streamSources.isNotEmpty) {
            liveMatches.add(primaryMatch!);
          }
          liveMatches.addAll(available.where((match) => match.id != primaryMatch?.id));
          final selectedMatches = liveMatches.take(4).toList();
          if (selectedMatches.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('এখন কোনো চালু লাইভ স্ট্রিম নেই। Admin Panel থেকে Live ম্যাচ ও অনুমোদিত Stream URL যোগ করুন।', textAlign: TextAlign.center),
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Text('একসঙ্গে সর্বোচ্চ ${selectedMatches.length}টি ভিডিও', style: const TextStyle(color: neon, fontWeight: FontWeight.w800)),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: selectedMatches.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.12,
                  ),
                  itemBuilder: (context, index) => MultiViewTile(match: selectedMatches[index]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class MultiViewTile extends StatefulWidget {
  const MultiViewTile({super.key, required this.match});
  final MatchItem match;

  @override
  State<MultiViewTile> createState() => _MultiViewTileState();
}

class _MultiViewTileState extends State<MultiViewTile> {
  VideoPlayerController? _controller;
  String? _error;
  bool _muted = true;
  bool _switching = false;
  int _sourceIndex = 0;
  Timer? _bufferWatchdog;

  List<Map<String, String>> get _sources => widget.match.streamSources;

  Future<void> _enableAdaptiveQuality(VideoPlayerController player) async {
    try {
      if (player.isVideoTrackSupportAvailable()) {
        await player.selectVideoTrack(null);
      }
    } catch (qualityError) {
      debugPrint('Multi-view adaptive quality unavailable: $qualityError');
    }
  }

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    _bufferWatchdog?.cancel();
    final old = _controller;
    _controller = null;
    old?.removeListener(_onPlayerChanged);
    await old?.dispose();
    if (!mounted) return;
    setState(() {
      _error = null;
      _sourceIndex = 0;
      _switching = false;
    });
    await _trySourceFrom(0);
  }

  Future<void> _trySourceFrom(int start) async {
    final sources = _sources;
    for (var index = start; index < sources.length; index++) {
      if (!mounted) return;
      VideoPlayerController? candidate;
      try {
        final uri = Uri.tryParse(sources[index]['url']!.trim());
        if (uri == null || !uri.hasScheme ||
            (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
          throw const FormatException('Invalid stream URL');
        }
        candidate = VideoPlayerController.networkUrl(uri);
        if (mounted) setState(() { _sourceIndex = index; _switching = true; });
        await candidate.initialize().timeout(const Duration(seconds: 30));
        if (!mounted) {
          await candidate.dispose();
          return;
        }
        await _enableAdaptiveQuality(candidate);
        await candidate.setVolume(0);
        await candidate.play();
        if (!mounted) {
          await candidate.dispose();
          return;
        }
        _controller = candidate;
        candidate.addListener(_onPlayerChanged);
        _bufferWatchdog?.cancel();
        setState(() { _switching = false; _error = null; });
        return;
      } catch (_) {
        candidate?.removeListener(_onPlayerChanged);
        await candidate?.dispose();
      }
    }
    if (mounted) {
      setState(() {
        _switching = false;
        _error = 'সব Stream Provider ব্যর্থ হয়েছে';
      });
    }
  }

  void _onPlayerChanged() {
    final player = _controller;
    if (!mounted || player == null || !player.value.isInitialized) return;
    if (player.value.hasError) {
      _failover();
      return;
    }
    if (player.value.isBuffering) {
      _bufferWatchdog ??= Timer(const Duration(seconds: 30), () {
        final current = _controller;
        if (mounted && current != null && current.value.isBuffering) _failover();
      });
    } else {
      _bufferWatchdog?.cancel();
      _bufferWatchdog = null;
    }
  }

  Future<void> _failover() async {
    if (_switching || !mounted) return;
    final next = _sourceIndex + 1;
    if (next >= _sources.length) {
      setState(() { _error = 'সব Stream Provider ব্যর্থ হয়েছে'; });
      return;
    }
    _switching = true;
    _bufferWatchdog?.cancel();
    final old = _controller;
    _controller = null;
    old?.removeListener(_onPlayerChanged);
    await old?.dispose();
    if (!mounted) return;
    setState(() { _error = null; });
    await _trySourceFrom(next);
  }

  Future<void> _toggleMute() async {
    final player = _controller;
    if (player == null || !player.value.isInitialized) return;
    final nextMuted = !_muted;
    try {
      await player.setVolume(nextMuted ? 0 : 1);
      if (mounted) setState(() => _muted = nextMuted);
    } catch (_) {
      if (mounted) setState(() => _error = 'সাউন্ড পরিবর্তন করা যায়নি।');
    }
  }

  @override
  void dispose() {
    _bufferWatchdog?.cancel();
    final player = _controller;
    player?.removeListener(_onPlayerChanged);
    player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = _controller;
    final ready = player != null && player.value.isInitialized;
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: liveRed.withOpacity(.65)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (ready)
                  Center(child: AspectRatio(aspectRatio: player.value.aspectRatio, child: VideoPlayer(player)))
                else
                  const ColoredBox(color: Colors.black),
                if (_error != null)
                  Center(child: Padding(padding: const EdgeInsets.all(8), child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)))),
                Positioned(
                  top: 3,
                  right: 3,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: _toggleMute,
                    icon: Icon(_muted ? Icons.volume_off : Icons.volume_up, color: Colors.white, size: 18),
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                  ),
                ),
                const Positioned(
                  top: 7,
                  left: 7,
                  child: Row(children: [
                    Icon(Icons.circle, color: liveRed, size: 8),
                    SizedBox(width: 4),
                    Text('LIVE', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                  ]),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
            color: const Color(0xFF172638),
            child: Text('${widget.match.teamA} vs ${widget.match.teamB}', maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }
}

class CountryCategoriesPage extends StatelessWidget {
  const CountryCategoriesPage({super.key});

  static const Map<String, String> defaultCountries = {
    'Bangladesh': '🇧🇩',
    'India': '🇮🇳',
    'Pakistan': '🇵🇰',
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('IPTV Categories')),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('channels').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('চ্যানেল লোড করা যায়নি।'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: neon));
            final countries = <String, String>{...defaultCountries};
            for (final doc in snapshot.data!.docs) {
              final data = doc.data();
              final name = (data['country'] ?? '').toString().trim();
              if (name.isNotEmpty) {
                final code = (data['countryCode'] ?? '').toString().trim().toUpperCase();
                countries[name] = _flagForCountry(code, name);
              }
            }
            final names = countries.keys.toList()..sort((a, b) {
              final defaults = defaultCountries.keys.toList();
              final ai = defaults.indexOf(a);
              final bi = defaults.indexOf(b);
              if (ai >= 0 && bi >= 0) return ai.compareTo(bi);
              if (ai >= 0) return -1;
              if (bi >= 0) return 1;
              return a.compareTo(b);
            });
            return GridView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: names.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10, childAspectRatio: .92,
              ),
              itemBuilder: (context, index) {
                final country = names[index];
                final count = snapshot.data!.docs.where((d) => (d.data()['country'] ?? '').toString().trim() == country).length;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CountryChannelsPage(country: country))),
                  child: Container(
                    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white12)),
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(countries[country] ?? '🌐', style: const TextStyle(fontSize: 34)),
                        const SizedBox(height: 7),
                        Text(country, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('$count channels', style: const TextStyle(fontSize: 10, color: Colors.white54)),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

String _flagForCountry(String code, String name) {
  if (code.length != 2) return CountryCategoriesPage.defaultCountries[name] ?? '🌐';
  return String.fromCharCodes(code.codeUnits.map((c) => 0x1F1E6 + c - 65));
}

class CountryChannelsPage extends StatelessWidget {
  const CountryChannelsPage({super.key, required this.country});
  final String country;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(country)),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('channels').where('country', isEqualTo: country).snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Center(child: Text('চ্যানেল লোড করা যায়নি।'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: neon));
            final docs = snapshot.data!.docs;
            if (docs.isEmpty) return const Center(child: Text('এই দেশের কোনো চ্যানেল এখনো যোগ করা হয়নি।'));
            return ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final data = docs[index].data();
                final name = (data['name'] ?? 'TV Channel').toString();
                final logo = (data['logoUrl'] ?? '').toString();
                final url = (data['streamUrl'] ?? '').toString().trim();
                return Card(
                  color: panel,
                  child: ListTile(
                    leading: logo.isEmpty
                        ? const CircleAvatar(child: Icon(Icons.live_tv))
                        : CircleAvatar(backgroundColor: Colors.white, backgroundImage: NetworkImage(logo)),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text((data['description'] ?? country).toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: const Icon(Icons.play_circle_fill, color: neon),
                    onTap: url.isEmpty ? null : () {
                      final match = MatchItem(docs[index].id, {
                        'title': name, 'teamA': country, 'teamB': name, 'status': 'Live',
                        'channel': name, 'streamUrl': url,
                      });
                      Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerPage(match: match)));
                    },
                  ),
                );
              },
            );
          },
        ),
      );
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
            CollectionAdminTab(collection: 'channels', title: 'Channel', fields: const ['name', 'country', 'countryCode', 'logoUrl', 'streamUrl', 'description']),
            CollectionAdminTab(collection: 'banners', title: 'Banner', fields: const ['title', 'imageUrl', 'targetUrl', 'active']),
            const AppSettingsAdminTab(),
          ]),
        ),
      );
}

class AppSettingsAdminTab extends StatefulWidget {
  const AppSettingsAdminTab({super.key});

  @override
  State<AppSettingsAdminTab> createState() => _AppSettingsAdminTabState();
}

class _AppSettingsAdminTabState extends State<AppSettingsAdminTab> {
  static const Map<String, String> labels = {
    'home_announcement': 'Home Update Announcement',
    'telegramUrl': 'Telegram Channel / Group URL',
    'contactUrl': 'Contact Link URL (optional)',
    'contactInfo': 'Contact Information',
    'about': 'About App',
    'copyright': 'Copyright Information',
    'shareUrl': 'App Share / Download URL',
    'updateUrl': 'App Update URL',
  };
  final Map<String, TextEditingController> controllers = {
    for (final key in labels.keys) key: TextEditingController(),
  };
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final docs = await FirebaseFirestore.instance.collection('settings').get();
      for (final doc in docs.docs) {
        final data = doc.data();
        final key = (data['key'] ?? '').toString();
        if (controllers.containsKey(key)) {
          controllers[key]!.text = (data['value'] ?? '').toString();
        }
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Settings load failed: $error')));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      final collection = FirebaseFirestore.instance.collection('settings');
      for (final entry in controllers.entries) {
        final found = await collection.where('key', isEqualTo: entry.key).limit(1).get();
        final data = {
          'key': entry.key,
          'value': entry.value.text.trim(),
          'description': labels[entry.key],
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (found.docs.isEmpty) {
          await collection.add({...data, 'createdAt': FieldValue.serverTimestamp()});
        } else {
          await collection.doc(found.docs.first.id).update(data);
        }
      }
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Settings saved')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Settings save failed: $error')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    for (final controller in controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator(color: neon));
    return Scaffold(
      backgroundColor: bg,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
        children: [
          const Text('এখান থেকে Home Announcement, Telegram, Contact, About ও Copyright-এর লেখা/লিংক নিয়ন্ত্রণ করুন।', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 12),
          for (final entry in labels.entries) ...[
            TextField(
              controller: controllers[entry.key],
              minLines: entry.key == 'about' || entry.key == 'copyright' || entry.key == 'contactInfo' || entry.key == 'home_announcement' ? 2 : 1,
              maxLines: entry.key == 'about' || entry.key == 'copyright' || entry.key == 'contactInfo' || entry.key == 'home_announcement' ? 5 : 1,
              keyboardType: entry.key.toLowerCase().contains('url') ? TextInputType.url : TextInputType.multiline,
              decoration: InputDecoration(labelText: entry.value, alignLabelWithHint: true),
            ),
            const SizedBox(height: 10),
          ],
          ElevatedButton.icon(
            onPressed: saving ? null : _save,
            icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black)) : const Icon(Icons.save),
            label: const Text('SAVE ALL SETTINGS'),
          ),
        ],
      ),
    );
  }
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

Future<void> _keepLatestFiveFinishedMatches() async {
  final snapshot = await matchesRef.where('status', isEqualTo: 'Finished').get();
  if (snapshot.docs.length <= 5) return;

  final docs = snapshot.docs.toList()
    ..sort((a, b) {
      final aValue = a.data()['startAt'];
      final bValue = b.data()['startAt'];
      final aDate = aValue is Timestamp ? aValue.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = bValue is Timestamp ? bValue.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
      return bDate.compareTo(aDate);
    });

  final batch = FirebaseFirestore.instance.batch();
  for (final doc in docs.skip(5)) {
    // Only Finished documents are queried above; Live and Upcoming are untouched.
    batch.delete(doc.reference);
  }
  await batch.commit();
}

Future<void> showMatchEditor(BuildContext context, {MatchItem? item}) async {
  final title = TextEditingController(text: item?.title ?? '');
  final teamA = TextEditingController(text: item?.teamA == 'Team A' ? '' : item?.teamA ?? '');
  final teamB = TextEditingController(text: item?.teamB == 'Team B' ? '' : item?.teamB ?? '');
  final teamALogo = TextEditingController(text: item?.teamALogoUrl ?? '');
  final teamBLogo = TextEditingController(text: item?.teamBLogoUrl ?? '');
  final score = TextEditingController(text: item?.score ?? '');
  final channel = TextEditingController(text: item?.channel ?? '');
  final streamSourcesText = TextEditingController(
    text: (item?.streamSources ?? const <Map<String, String>>[])
        .map((source) => '${source['provider']} | ${source['url']}')
        .join('\n'),
  );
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
                TextField(
                  controller: teamALogo,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'Team A Logo URL (optional)', hintText: 'https://.../team-a-logo.png'),
                ),
                const SizedBox(height: 9),
                TextField(
                  controller: teamBLogo,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(labelText: 'Team B Logo URL (optional)', hintText: 'https://.../team-b-logo.png'),
                ),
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
                TextField(
                  controller: streamSourcesText,
                  minLines: 3,
                  maxLines: 6,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    labelText: 'Stream links — one per line',
                    hintText: 'Provider A | https://provider-a.example/live.m3u8\nProvider B | https://provider-b.example/live.m3u8',
                    helperText: 'প্রথম লিংক ব্যর্থ হলে পরের Provider-এর লিংক স্বয়ংক্রিয়ভাবে চেষ্টা হবে।',
                  ),
                ),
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
              final parsedSources = <Map<String, String>>[];
              for (final rawLine in streamSourcesText.text.split(RegExp(r'\r?\n'))) {
                final line = rawLine.trim();
                if (line.isEmpty) continue;
                final separator = line.indexOf('|');
                final provider = separator >= 0 ? line.substring(0, separator).trim() : 'Provider ${parsedSources.length + 1}';
                final url = separator >= 0 ? line.substring(separator + 1).trim() : line;
                final uri = Uri.tryParse(url);
                if (uri == null || !uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('ভুল Stream URL: $url')));
                  return;
                }
                parsedSources.add({'provider': provider.isEmpty ? 'Provider ${parsedSources.length + 1}' : provider, 'url': url});
              }
              final data = <String, dynamic>{
                'title': title.text.trim(),
                'teamA': teamA.text.trim(),
                'teamB': teamB.text.trim(),
                'teamALogoUrl': teamALogo.text.trim(),
                'teamBLogoUrl': teamBLogo.text.trim(),
                'score': score.text.trim(),
                'sport': sport,
                'status': status,
                'channel': channel.text.trim(),
                'streamUrl': parsedSources.isEmpty ? '' : parsedSources.first['url']!,
                'streamSources': parsedSources,
                'imageUrl': image.text.trim(),
                'startAt': Timestamp.fromDate(startAt),
                if (status == 'Finished') 'finishedAt': (item?.status.toLowerCase() == 'finished' && item?.data['finishedAt'] is Timestamp)
                    ? item!.data['finishedAt']
                    : Timestamp.fromDate(DateTime.now()),
                if (status != 'Finished') 'finishedAt': FieldValue.delete(),
                'updatedAt': FieldValue.serverTimestamp(),
              };
              try {
                if (item == null) {
                  data['createdAt'] = FieldValue.serverTimestamp();
                  await matchesRef.add(data);
                } else {
                  await matchesRef.doc(item.id).update(data);
                }
                if (status == 'Finished') {
                  try {
                    await _keepLatestFiveFinishedMatches();
                  } catch (retentionError) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Match saved, but Finished history cleanup failed: $retentionError')),
                      );
                    }
                  }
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
  bool isLoading = true;
  double volume = 1.0;
  bool _reportedPlayerError = false;
  bool _isPipMode = false;
  bool _fillScreen = true;
  bool _switchingSource = false;
  int _sourceIndex = 0;
  Timer? _bufferWatchdog;

  List<Map<String, String>> get _sources => widget.match.streamSources;

  Future<void> _enableAdaptiveQuality(VideoPlayerController player) async {
    try {
      if (player.isVideoTrackSupportAvailable()) {
        // Clear any fixed video-track override so Media3 ExoPlayer can
        // adapt quality automatically to the available network bandwidth.
        await player.selectVideoTrack(null);
      }
    } catch (qualityError) {
      debugPrint('Adaptive video quality is unavailable for this stream: $qualityError');
    }
  }

  @override
  void initState() {
    super.initState();
    pipChannel.setMethodCallHandler((call) async {
      if (call.method == 'pipModeChanged' && mounted) {
        setState(() => _isPipMode = call.arguments == true);
      }
    });
    _init();
  }

  Future<void> _openMultiView() async {
    final c = controller;
    final wasPlaying = c != null && c.value.isInitialized && c.value.isPlaying;
    if (wasPlaying) await c.pause();
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => MultiViewPage(primaryMatch: widget.match)));
    if (mounted && wasPlaying && c.value.isInitialized) {
      await c.play();
      if (mounted) setState(() {});
    }
  }

  Future<void> _enterPictureInPicture() async {
    try {
      final c = controller;
      if (c == null || !c.value.isInitialized) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ভিডিও চালু হওয়ার পর Floating Player ব্যবহার করুন।')),
          );
        }
        return;
      }
      final ratio = c.value.aspectRatio;
      final aspectWidth = (ratio >= 1 ? 16 : (ratio * 16).round().clamp(1, 16)).toInt();
      final aspectHeight = (ratio >= 1 ? (16 / ratio).round().clamp(1, 16) : 16).toInt();
      final entered = await pipChannel.invokeMethod<bool>(
        'enterPictureInPicture',
        {'aspectWidth': aspectWidth, 'aspectHeight': aspectHeight},
      );
      if (entered != true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('এই ডিভাইসে Floating Player চালু করা যায়নি।')),
        );
      }
    } on PlatformException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Floating Player সমর্থিত নয়।')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Floating Player চালু করা যায়নি: $e')),
        );
      }
    }
  }

  Future<void> _init() async {
    _bufferWatchdog?.cancel();
    final oldController = controller;
    controller = null;
    if (oldController != null) {
      oldController.removeListener(_onControllerChanged);
      await oldController.dispose();
    }
    if (!mounted) return;
    setState(() {
      isLoading = true;
      error = null;
      _reportedPlayerError = false;
      _sourceIndex = 0;
      _switchingSource = false;
    });
    await _trySourceFrom(0);
  }

  Future<void> _trySourceFrom(int startIndex) async {
    final sources = _sources;
    for (var index = startIndex; index < sources.length; index++) {
      if (!mounted) return;
      VideoPlayerController? candidate;
      try {
        final uri = Uri.tryParse(sources[index]['url']!.trim());
        if (uri == null || !uri.hasScheme ||
            (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
          throw const FormatException('Invalid stream URL');
        }
        candidate = VideoPlayerController.networkUrl(uri);
        setState(() {
          _sourceIndex = index;
          _switchingSource = true;
          isLoading = true;
          error = null;
        });
        // Give slower mobile networks more time to establish the stream.
        await candidate.initialize().timeout(const Duration(seconds: 30));
        if (!mounted) {
          await candidate.dispose();
          return;
        }
        await _enableAdaptiveQuality(candidate);
        await candidate.setVolume(volume);
        await candidate.play();
        if (!mounted) {
          await candidate.dispose();
          return;
        }
        controller = candidate;
        candidate.addListener(_onControllerChanged);
        _reportedPlayerError = false;
        _bufferWatchdog?.cancel();
        setState(() {
          isLoading = false;
          _switchingSource = false;
          error = null;
        });
        return;
      } catch (_) {
        if (candidate != null) {
          candidate.removeListener(_onControllerChanged);
          if (identical(controller, candidate)) controller = null;
          await candidate.dispose();
        }
      }
    }
    if (!mounted) return;
    setState(() {
      isLoading = false;
      _switchingSource = false;
      error = sources.isEmpty
          ? 'এই ম্যাচের জন্য কোনো Stream Link দেওয়া হয়নি।'
          : 'সব Provider-এর Stream Link চেষ্টা করা হয়েছে, কিন্তু কোনোটি চালু হয়নি।';
    });
  }

  Future<void> _failoverToNextSource() async {
    if (_switchingSource || !mounted) return;
    final nextIndex = _sourceIndex + 1;
    if (nextIndex >= _sources.length) {
      setState(() {
        isLoading = false;
        error = 'সব Provider-এর Stream Link বন্ধ বা অনুপলব্ধ।';
      });
      return;
    }
    _switchingSource = true;
    _bufferWatchdog?.cancel();
    final failed = controller;
    controller = null;
    if (failed != null) {
      failed.removeListener(_onControllerChanged);
      await failed.dispose();
    }
    if (!mounted) return;
    setState(() {
      isLoading = true;
      error = null;
      _reportedPlayerError = false;
    });
    await _trySourceFrom(nextIndex);
  }

  void _onControllerChanged() {
    final c = controller;
    if (!mounted || c == null || !c.value.isInitialized) return;
    if (c.value.hasError && !_reportedPlayerError) {
      _reportedPlayerError = true;
      _failoverToNextSource();
      return;
    }
    if (c.value.isBuffering) {
      // Avoid switching providers too aggressively on temporarily slow networks.
      _bufferWatchdog ??= Timer(const Duration(seconds: 30), () {
        final current = controller;
        if (mounted && current != null && current.value.isBuffering) {
          _failoverToNextSource();
        }
      });
    } else {
      _bufferWatchdog?.cancel();
      _bufferWatchdog = null;
    }
  }

  Future<void> _setVolume(double value) async {
    final c = controller;
    if (c == null || !c.value.isInitialized) return;
    final safeValue = value.clamp(0.0, 1.0).toDouble();
    try {
      await c.setVolume(safeValue);
      if (mounted) setState(() => volume = safeValue);
    } catch (e) {
      if (mounted) setState(() => error = 'সাউন্ড নিয়ন্ত্রণ করা যায়নি: $e');
    }
  }

  Future<void> _togglePlayback() async {
    final c = controller;
    if (c == null || !c.value.isInitialized) return;
    try {
      if (c.value.isPlaying) {
        await c.pause();
      } else {
        await c.play();
      }
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => error = 'ভিডিও চালু/বন্ধ করা যায়নি: $e');
    }
  }

  Future<void> _toggleFullscreen() async {
    try {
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
    } catch (e) {
      if (mounted) setState(() => error = 'Full screen চালু করা যায়নি: $e');
    }
  }

  @override
  void dispose() {
    _bufferWatchdog?.cancel();
    pipChannel.setMethodCallHandler(null);
    SystemChrome.setPreferredOrientations(const [DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    final c = controller;
    if (c != null) {
      c.removeListener(_onControllerChanged);
      c.dispose();
    }
    super.dispose();
  }

  Widget _videoView() {
    final c = controller;
    final ready = c != null && c.value.isInitialized;
    final videoWidth = ready ? c.value.size.width : 16.0;
    final videoHeight = ready ? c.value.size.height : 9.0;
    final content = Stack(
      fit: StackFit.expand,
      children: [
        if (ready)
          ClipRect(
            child: FittedBox(
              fit: isFullscreen && _fillScreen ? BoxFit.cover : BoxFit.contain,
              child: SizedBox(width: videoWidth, height: videoHeight, child: VideoPlayer(c)),
            ),
          )
        else
          const SizedBox.expand(),
        if (error != null)
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.orangeAccent, size: 34),
                const SizedBox(height: 9),
                Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 12),
                ElevatedButton.icon(onPressed: isLoading ? null : _init, icon: const Icon(Icons.refresh), label: const Text('আবার চেষ্টা করুন')),
              ],
            ),
          ),
        if (ready && error == null) ...[
          Positioned(
            left: 10, right: 10, bottom: 12,
            child: Row(children: [
              IconButton(
                tooltip: volume == 0 ? 'Unmute' : 'Mute',
                visualDensity: VisualDensity.compact,
                onPressed: () => _setVolume(volume == 0 ? 1 : 0),
                icon: Icon(volume == 0 ? Icons.volume_off : Icons.volume_up, color: Colors.white),
              ),
              Expanded(child: Slider(value: volume, min: 0, max: 1, onChanged: _setVolume, activeColor: neon, inactiveColor: Colors.white30)),
            ]),
          ),
          Positioned(left: 0, right: 0, bottom: 0, child: VideoProgressIndicator(c, allowScrubbing: true)),
          Center(child: IconButton.filled(onPressed: _togglePlayback, icon: Icon(c.value.isPlaying ? Icons.pause : Icons.play_arrow))),
        ],
        Positioned(
          top: 8, left: 8,
          child: IconButton.filled(
            tooltip: 'Floating Player',
            style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
            onPressed: _enterPictureInPicture,
            icon: const Icon(Icons.picture_in_picture_alt),
          ),
        ),
        if (isFullscreen)
          Positioned(
            top: 8, right: 100,
            child: IconButton.filled(
              tooltip: _fillScreen ? 'Fit video (show full frame)' : 'Fill screen (crop edges)',
              style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
              onPressed: () => setState(() => _fillScreen = !_fillScreen),
              icon: Icon(_fillScreen ? Icons.fit_screen : Icons.crop_free),
            ),
          ),
        Positioned(
          top: 8, right: 54,
          child: IconButton.filled(
            tooltip: 'Multi-view',
            style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
            onPressed: _openMultiView,
            icon: const Icon(Icons.grid_view_rounded),
          ),
        ),
        Positioned(
          top: 8, right: 8,
          child: IconButton.filled(
            tooltip: isFullscreen ? 'Exit full screen' : 'Full screen',
            style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
            onPressed: _toggleFullscreen,
            icon: Icon(isFullscreen ? Icons.fullscreen_exit : Icons.fullscreen),
          ),
        ),
      ],
    );
    if (isFullscreen || _isPipMode) {
      return SizedBox.expand(child: ColoredBox(color: Colors.black, child: content));
    }
    return AspectRatio(
      aspectRatio: ready ? c.value.aspectRatio : 16 / 9,
      child: ColoredBox(color: Colors.black, child: content),
    );
  }
  @override
  Widget build(BuildContext context) {
    if (_isPipMode) {
      return Scaffold(backgroundColor: Colors.black, body: SizedBox.expand(child: _videoView()));
    }
    if (isFullscreen) {
      return Scaffold(backgroundColor: Colors.black, body: SizedBox.expand(child: _videoView()));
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
            Text(
              widget.match.channel.isEmpty ? 'লাইভ স্ট্রিম' : 'Channel: ${widget.match.channel}',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 8),
            const Text('Only use streams you own or are licensed to display.', style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}