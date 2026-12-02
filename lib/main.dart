
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const GlobalSportsLive());
}

class GlobalSportsLive extends StatelessWidget {
  const GlobalSportsLive({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Global Sports Live',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF101820),
        primaryColor: const Color(0xFF00C853),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF17232D),
        title: const Text(
          'GLOBAL SPORTS LIVE',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: const Icon(Icons.menu),
        actions: const [
          Icon(Icons.notifications_none),
          SizedBox(width: 16),
          Icon(Icons.favorite_border),
          SizedBox(width: 16),
          Icon(Icons.search),
          SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF164B36),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WELCOME TO GLOBAL SPORTS LIVE',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 8),
                Text('Your world of sports, all in one place.'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'SPORTS',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              SportItem(icon: Icons.sports_cricket, name: 'Cricket'),
              SportItem(icon: Icons.sports_soccer, name: 'Football'),
              SportItem(icon: Icons.sports_basketball, name: 'Basketball'),
              SportItem(icon: Icons.sports_tennis, name: 'Tennis'),
            ],
          ),
          const SizedBox(height: 28),
          const Text(
            'MATCHES',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),

          MatchCard(
            tournament: 'VIDEO PLAYER TEST',
            team1: 'TEST STREAM',
            team2: 'HLS VIDEO',
            status: 'TAP TO PLAY',
            time: 'Demo Video',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PlayerScreen(),
                ),
              );
            },
          ),

          const MatchCard(
            tournament: 'INTERNATIONAL FOOTBALL',
            team1: 'BRAZIL',
            team2: 'ARGENTINA',
            status: 'UPCOMING',
            time: 'Coming Soon',
          ),
          const MatchCard(
            tournament: 'TENNIS CHAMPIONSHIP',
            team1: 'PLAYER A',
            team2: 'PLAYER B',
            status: 'UPCOMING',
            time: 'Coming Soon',
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF17232D),
        selectedItemColor: const Color(0xFF00C853),
        unselectedItemColor: Colors.white60,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.live_tv),
            label: 'TV Mode',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.category),
            label: 'Categories',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.video_library),
            label: 'Highlights',
          ),
        ],
      ),
    );
  }
}

class SportItem extends StatelessWidget {
  final IconData icon;
  final String name;

  const SportItem({
    super.key,
    required this.icon,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: const Color(0xFF203744),
          child: Icon(
            icon,
            color: const Color(0xFF00C853),
            size: 27,
          ),
        ),
        const SizedBox(height: 7),
        Text(name, style: const TextStyle(fontSize: 11)),
      ],
    );
  }
}

class MatchCard extends StatelessWidget {
  final String tournament;
  final String team1;
  final String team2;
  final String status;
  final String time;
  final VoidCallback? onTap;

  const MatchCard({
    super.key,
    required this.tournament,
    required this.team1,
    required this.team2,
    required this.status,
    required this.time,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1B2A35),
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tournament,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    team1,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'VS',
                    style: TextStyle(color: Colors.white54),
                  ),
                  Text(
                    team2,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    status,
                    style: const TextStyle(color: Color(0xFF00C853)),
                  ),
                  Text(
                    time,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ],
          ),
        ),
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
  late VideoPlayerController _controller;

  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _controller = VideoPlayerController.networkUrl(
      Uri.parse(
        'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
      ),
    );

    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      await _controller.initialize();

      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      await _controller.play();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF17232D),
        title: const Text('VIDEO PLAYER TEST'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_loading)
                const CircularProgressIndicator(
                  color: Color(0xFF00C853),
                )
              else if (_error != null)
                Column(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 45,
                    ),
                    const SizedBox(height: 12),
                    const Text('ভিডিও চালু করা যায়নি।'),
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              else if (_controller.value.isInitialized)
                Column(
                  children: [
                    AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: VideoPlayer(_controller),
                    ),
                    const SizedBox(height: 16),
                    IconButton(
                      iconSize: 48,
                      color: const Color(0xFF00C853),
                      icon: Icon(
                        _controller.value.isPlaying
                            ? Icons.pause_circle
                            : Icons.play_circle,
                      ),
                      onPressed: () {
                        setState(() {
                          if (_controller.value.isPlaying) {
                            _controller.pause();
                          } else {
                            _controller.play();
                          }
                        });
                      },
                    ),
                  ],
                ),
              const SizedBox(height: 20),
              const Text(
                'এটি একটি পরীক্ষামূলক ভিডিও। আসল খেলা নয়।',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
