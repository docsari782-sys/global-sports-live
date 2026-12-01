

import 'package:flutter/material.dart';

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
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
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
          const MatchCard(
            tournament: 'INTERNATIONAL CRICKET',
            team1: 'BANGLADESH',
            team2: 'INDIA',
            status: 'DEMO MATCH',
            time: 'Coming Soon',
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
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.live_tv), label: 'TV Mode'),
          BottomNavigationBarItem(icon: Icon(Icons.category), label: 'Categories'),
          BottomNavigationBarItem(icon: Icon(Icons.video_library), label: 'Highlights'),
        ],
      ),
    );
  }
}

class SportItem extends StatelessWidget {
  final IconData icon;
  final String name;

  const SportItem({super.key, required this.icon, required this.name});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 27,
          backgroundColor: const Color(0xFF203744),
          child: Icon(icon, color: const Color(0xFF00C853), size: 27),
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

  const MatchCard({
    super.key,
    required this.tournament,
    required this.team1,
    required this.team2,
    required this.status,
    required this.time,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF1B2A35),
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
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
                Text(team1, style: const TextStyle(fontWeight: FontWeight.bold)),
                const Text('VS', style: TextStyle(color: Colors.white54)),
                Text(team2, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(status, style: const TextStyle(color: Color(0xFF00C853))),
                Text(time, style: const TextStyle(color: Colors.white70)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
