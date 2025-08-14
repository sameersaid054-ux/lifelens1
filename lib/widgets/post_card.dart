import 'package:flutter/material.dart';

class PostCard extends StatelessWidget {
  final String user;
  final String mood;
  final String imagePath;
  final String caption;
  final String music;

  const PostCard({
    super.key,
    required this.user,
    required this.mood,
    required this.imagePath,
    required this.caption,
    required this.music,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(
              backgroundImage: AssetImage('assets/images/avatar_1.png'),
            ),
            title: Text(user),
            subtitle: Text(mood),
            trailing: const Icon(Icons.more_vert),
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset(
                imagePath,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              caption,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                const Icon(Icons.music_note, size: 18, color: Colors.deepOrange),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    music,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
