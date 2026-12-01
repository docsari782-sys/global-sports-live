import 'package:flutter/material.dart';

void main() => runApp(const GlobalSportsLiveApp());

class GlobalSportsLiveApp extends StatelessWidget {
  const GlobalSportsLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Global Sports Live',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF080D18),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A18),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final matches = [
      ('Cricket', 'Bangladesh', 'India', 'DEMO'),
      ('Football', 'Real Madrid', 'Barcelona', 'UPCOMING'),
      ('Cricket', 'Australia', 'England', 'DEMO'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('GLOBAL SPORTS LIVE',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none)),
          IconButton(onPressed: () {}, icon: const Icon(Icons.search)),
        ],
      ),
      drawer: const Drawer(
        child: SafeArea(
          child: ListTile(
            leading: Icon(Icons.sports),
            title: Text('Global Sports Live'),
            subtitle: Text('Demo V1'),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: const LinearGradient(
                colors: [Color(0xFF7D2B12), Color(0xFF17233D)],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('WELCOME TO', style: TextStyle(color: Colors.white70)),
                SizedBox(height: 6),
                Text('GLOBAL SPORTS LIVE',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                SizedBox(height: 6),
                Text('Your sports. One destination.'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text('SPORTS', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: const [
              SportChip(icon: Icons.sports_cricket, label: 'Cricket'),
              SportChip(icon: Icons.sports_soccer, label: 'Football'),
              SportChip(icon: Icons.sports_basketball, label: 'Basketball'),
              SportChip(icon: Icons.sports_tennis, label: 'Tennis'),
            ],
          ),
          const SizedBox(height: 24),
          const Text('MATCHES', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (final m in matches)
            MatchTile(sport: m.$1, home: m.$2, away: m.$3, status: m.$4),
          const SizedBox(height: 18),
          const Text(
            'Demo interface only. Live video will work after adding an authorized stream.',
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101827),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.live_tv_outlined), label: 'Live'),
          NavigationDestination(icon: Icon(Icons.category_outlined), label: 'Sports'),
          NavigationDestination(icon: Icon(Icons.star_outline), label: 'Favorites'),
        ],
      ),
    );
  }
}

class SportChip extends StatelessWidget {
  const SportChip({super.key, required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        backgroundColor: const Color(0xFF17233D),
      );
}

class MatchTile extends StatelessWidget {
  const MatchTile({
    super.key,
    required this.sport,
    required this.home,
    required this.away,
    required this.status,
  });
  final String sport, home, away, status;

  @override
  Widget build(BuildContext context) => Card(
        color: const Color(0xFF111B2C),
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Text('$home  vs  $away',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(sport),
          trailing: Text(status,
              style: TextStyle(
                color: status == 'DEMO' ? const Color(0xFFFF8A32) : Colors.white60,
                fontWeight: FontWeight.bold,
                fontSize: 11,
              )),
          onTap: () => showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('$home vs $away'),
              content: const Text(
                'This is a demo match card. Add an authorized video stream to test playback.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        ),
      );
}
