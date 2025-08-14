import 'package:flutter/material.dart';

class LifeBoardJourneyScreen extends StatelessWidget {
  const LifeBoardJourneyScreen({super.key});

  Widget buildJourneyCard(String title, String description, IconData icon) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: ListTile(
        leading: Icon(icon, size: 32, color: Colors.blueAccent),
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        subtitle: Text(description),
        onTap: () {
          // In future: navigate to detailed moment
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("LifeBoard Journey")),
      body: ListView(
        children: [
          buildJourneyCard("Your First Post", "Look back at your very first moment!", Icons.auto_awesome),
          buildJourneyCard("Most Loved Mood", "This mood got the most hearts ❤️", Icons.favorite),
          buildJourneyCard("Longest Streak", "You stayed active for 10 days in a row!", Icons.bolt),
          buildJourneyCard("First Friend", "Remember when you added your first connection?", Icons.person),
        ],
      ),
    );
  }
}
