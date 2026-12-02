
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

const Color bg = Color(0xFF080D0B);
const Color panel = Color(0xFF121B17);
const Color panel2 = Color(0xFF1A2720);
const Color neon = Color(0xFF00F58A);
const Color muted = Color(0xFF89968E);

// Match data structure.
// Later, this data can be loaded from the server.
class MatchData {
  final String id;
  final String sport;
  final String tournament;
  final String team1;
  final String team2;
  final String status;
  final String time;
  final String score1;
  final String score2;
  final bool hasStream;

  const MatchData({
    required this.id,
    required this.sport,
    required this.tournament,
    required this.team1,
    required this.team2,
    required this.status,
    required this.time,
    this.score1 = '',
    this.score2 = '',
    this.hasStream = false,
  });
}

// Temporary demo data.
// Real matches will come from the server later.
const List<MatchData> matches = [
  MatchData(
    id: 'test',
    sport: 'Cricket',
    tournament: 'VIDEO PLAYER TEST',
    team1: 'TEAM A',
    team2: 'TEAM B',
    status: 'LIVE',
    time: 'Demo Stream',
    hasStream: true,
  ),
  MatchData(
    id: 'football1',
    sport: 'Football',
    tournament: 'INTERNATIONAL FOOTBALL',
    team1: 'BRAZIL',
    team2: 'ARGENTINA',
    status: 'UPCOMING',
    time: 'Coming Soon',
  ),
  MatchData(
    id: 'cricket1',
    sport: 'Cricket',
    tournament: 'INTERNATIONAL CRICKET',
    team1: 'INDIA',
    team2: 'AUSTRALIA',
    status: 'UPCOMING',
    time: 'Coming Soon',
  ),
  MatchData(
    id: 'tennis1',
    sport: 'Tennis',
    tournament: 'TENNIS CHAMPIONSHIP',
    team1: 'PLAYER A',
    team2: 'PLAYER B',
    status: 'UPCOMING',
    time: 'Coming Soon',
  ),
];

void main() {
  runApp(const GlobalSportsLive());
}

class GlobalSportsLive extends StatelessWidget {
  const GlobalSportsLive({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Global Sports Live',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: neon,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int selectedTab = 0;
  String selectedSport = 'All';
  final Set<String> favorites = {};

  void toggleFavorite(String id) {
    setState(() {
      if (favorites.contains(id)) {
        favorites.remove(id);
      } else {
        favorites.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: selectedTab,
          children: [
            buildHome(),
            buildLivePage(),
            buildSportsPage(),
            buildFavoritesPage(),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101713),
        indicatorColor: neon.withOpacity(0.15),
        selectedIndex: selectedTab,
        onDestinationSelected: (index) {
          setState(() {
            selectedTab = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home, color: neon),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.live_tv_outlined),
            selectedIcon: Icon(Icons.live_tv, color: neon),
            label: 'Live',
          ),
          NavigationDestination(
            icon: Icon(Icons.sports_outlined),
            selectedIcon: Icon(Icons.sports, color: neon),
            label: 'Sports',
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

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: neon,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.sports,
              color: Colors.black,
              size: 27,
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GLOBAL SPORTS',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.1,
                  ),
                ),
                Text(
                  'LIVE YOUR GAME',
                  style: TextStyle(
                    color: neon,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: Colors.white),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(
              Icons.notifications_none,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHome() {
    final filtered = matches.where((match) {
      return selectedSport == 'All' ||
          match.sport == selectedSport;
    }).toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        buildHeader(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: buildHero(),
        ),
        const SizedBox(height: 25),
        sectionTitle('EXPLORE SPORTS', 'All Sports'),
        const SizedBox(height: 14),
        buildSportCategories(),
        const SizedBox(height: 27),
        sectionTitle('LIVE NOW', 'See All'),
        const SizedBox(height: 13),
        ...matches
            .where((m) => m.status == 'LIVE')
            .map((m) => buildMatchCard(m)),
        const SizedBox(height: 20),
        sectionTitle('UPCOMING MATCHES', 'View All'),
        const SizedBox(height: 13),
        ...filtered
            .where((m) => m.status == 'UPCOMING')
            .map((m) => buildMatchCard(m)),
        const SizedBox(height: 30),
        const Center(
          child: Text(
            'GLOBAL SPORTS LIVE',
            style: TextStyle(
              color: muted,
              fontSize: 11,
              letterSpacing: 2,
            ),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  Widget buildHero() {
    return Container(
      height: 190,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF17442F),
            Color(0xFF0D2118),
            Color(0xFF111A15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: neon.withOpacity(0.25),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            right: -8,
            bottom: -12,
            child: Icon(
              Icons.sports_soccer,
              size: 140,
              color: Color(0xFF24533B),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: neon,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'SPORTS • EVERYWHERE',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const Spacer(),
              const Text(
                'ALL SPORTS.\nONE DESTINATION.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Your world of sports starts here.',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget sectionTitle(String title, String action) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          Text(
            action,
            style: const TextStyle(
              color: neon,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildSportCategories() {
    final sports = [
      ('All', Icons.grid_view_rounded),
      ('Cricket', Icons.sports_cricket),
      ('Football', Icons.sports_soccer),
      ('Tennis', Icons.sports_tennis),
      ('Basketball', Icons.sports_basketball),
    ];

    return SizedBox(
      height: 92,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        scrollDirection: Axis.horizontal,
        itemCount: sports.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final name = sports[index].$1;
          final icon = sports[index].$2;
          final active = selectedSport == name;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedSport = name;
              });
            },
            child: Container(
              width: 76,
              decoration: BoxDecoration(
                color: active ? neon : panel,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: active ? neon : Colors.white10,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    color: active ? Colors.black : neon,
                    size: 26,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    name,
                    style: TextStyle(
                      color: active ? Colors.black : Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget buildMatchCard(MatchData match) {
    final isLive = match.status == 'LIVE';
    final isSaved = favorites.contains(match.id);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isLive
              ? neon.withOpacity(0.3)
              : Colors.white10,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    match.tournament,
                    style: const TextStyle(
                      color: muted,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                if (isLive)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: neon.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 7,
                          color: neon,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'LIVE',
                          style: TextStyle(
                            color: neon,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  const Text(
                    'UPCOMING',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () => toggleFavorite(match.id),
                  icon: Icon(
                    isSaved
                        ? Icons.favorite
                        : Icons.favorite_border,
                    color: isSaved ? neon : muted,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: teamBox(match.team1),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      color: neon,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ),
                Expanded(
                  child: teamBox(match.team2),
                ),
              ],
            ),
            const SizedBox(height: 15),
            const Divider(color: Colors.white10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  match.time,
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                if (match.hasStream)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PlayerScreen(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.play_circle_fill,
                      color: neon,
                      size: 19,
                    ),
                    label: const Text(
                      'WATCH NOW',
                      style: TextStyle(
                        color: neon,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                else
                  const Text(
                    'Details coming soon',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget teamBox(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13),
      decoration: BoxDecoration(
        color: panel2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }

  Widget buildLivePage() {
    final liveMatches =
        matches.where((m) => m.status == 'LIVE').toList();

    return ListView(
      children: [
        buildHeader(),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 18),
          child: Text(
            'LIVE SPORTS',
            style: TextStyle(
              color: neon,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (liveMatches.isEmpty)
          emptyMessage('No live matches right now.')
        else
          ...liveMatches.map((m) => buildMatchCard(m)),
      ],
    );
  }

  Widget buildSportsPage() {
    return ListView(
      children: [
        buildHeader(),
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'ALL SPORTS',
            style: TextStyle(
              color: neon,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        buildSportCategories(),
        const SizedBox(height: 20),
        ...matches.map((m) => buildMatchCard(m)),
      ],
    );
  }

  Widget buildFavoritesPage() {
    final savedMatches =
        matches.where((m) => favorites.contains(m.id)).toList();

    return ListView(
      children: [
        buildHeader(),
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'SAVED MATCHES',
            style: TextStyle(
              color: neon,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
        if (savedMatches.isEmpty)
          emptyMessage('Your favorite matches will appear here.')
        else
          ...savedMatches.map((m) => buildMatchCard(m)),
      ],
    );
  }

  Widget emptyMessage(String message) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          const Icon(
            Icons.sports,
            size: 45,
            color: muted,
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted),
          ),
        ],
      ),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late VideoPlayerController controller;
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();

    controller = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
      ),
    );

    initializeVideo();
  }

  Future<void> initializeVideo() async {
    try {
      await controller.initialize();

      if (!mounted) return;

      setState(() {
        loading = false;
      });

      await controller.play();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
        error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        title: const Text(
          'GLOBAL SPORTS LIVE',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: neon.withOpacity(0.25),
                  ),
                ),
                padding: const EdgeInsets.all(10),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: neon,
                          ),
                        )
                      : error != null
                          ? Center(
                              child: Text(
                                'Video could not be played.\n$error',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : VideoPlayer(controller),
                ),
              ),
              const SizedBox(height: 20),
              if (!loading && error == null)
                IconButton(
                  iconSize: 52,
                  color: neon,
                  onPressed: () {
                    setState(() {
                      if (controller.value.isPlaying) {
                        controller.pause();
                      } else {
                        controller.play();
                      }
                    });
                  },
                  icon: Icon(
                    controller.value.isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_fill,
                  ),
                ),
              const SizedBox(height: 10),
              const Text(
                'DEMO VIDEO PLAYER',
                style: TextStyle(
                  color: neon,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'This is a test stream, not a live sports broadcast.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
