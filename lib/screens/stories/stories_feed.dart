import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

// Import the story viewer screen:
import 'story_viewer_screen.dart';

class StoriesFeed extends StatefulWidget {
  const StoriesFeed({super.key});

  @override
  State<StoriesFeed> createState() => _StoriesFeedState();
}

class _StoriesFeedState extends State<StoriesFeed> {
  String? currentUid;
  List<String> myFriends = [];

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    currentUid = user?.uid;
    _loadMyFriends();
  }

  Future<void> _loadMyFriends() async {
    if (currentUid == null) return;
    final doc = await FirebaseFirestore.instance.collection('users').doc(currentUid).get();
    final data = doc.data() ?? {};
    final List<dynamic> friends = data['friends'] ?? [];
    if (mounted) setState(() => myFriends = List<String>.from(friends));
  }

  Stream<QuerySnapshot> _storiesStream() {
    final now = Timestamp.now();
    return FirebaseFirestore.instance
        .collection('stories')
        .where('expiresAt', isGreaterThan: now)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // Static fallback stories
  final List<Map<String, dynamic>> staticStories = [
    {
      'ownerId': 'StaticUser1',
      'mediaType': 'image',
      'mediaUrl': 'https://picsum.photos/70?random=1',
      'backgroundColor': 0xFF7D5A5A,
      'isStatic': true,
    },
    {
      'ownerId': 'StaticUser2',
      'mediaType': 'text',
      'mediaUrl': '',
      'backgroundColor': 0xFF4285F4,
      'isStatic': true,
    },
    {
      'ownerId': 'StaticUser3',
      'mediaType': 'video',
      'mediaUrl': 'https://picsum.photos/70?random=2',
      'backgroundColor': 0xFFDB4437,
      'isStatic': true,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: _storiesStream(),
      builder: (context, snap) {
        // Show loading indicator while connecting
        if (snap.connectionState == ConnectionState.waiting) {
          return SizedBox(
            height: 100,
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        List<Map<String, dynamic>> storiesToShow = [];

        if (snap.hasData && snap.data!.docs.isNotEmpty) {
          final docs = snap.data!.docs;
          storiesToShow = docs.where((d) {
            final data = d.data() as Map<String, dynamic>;
            final owner = data['ownerId'] as String? ?? '';
            final visibility = data['visibility'] as String? ?? 'friends';
            if (visibility == 'public') return true;
            if (owner == currentUid) return true;
            if (myFriends.contains(owner)) return true;
            return false;
          }).map((d) => d.data() as Map<String, dynamic>).toList();
        }

        // Use static stories if nothing from Firebase
        if (storiesToShow.isEmpty) {
          storiesToShow = staticStories;
        }

        return SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: storiesToShow.length,
            itemBuilder: (context, index) {
              final data = storiesToShow[index];
              final mediaType = data['mediaType'] ?? 'image';
              final mediaUrl = data['mediaUrl'] ?? '';
              final bgColor = Color(data['backgroundColor'] ?? 0xFF7D5A5A);
              final ownerId = data['ownerId'] ?? '';
              final isStatic = data['isStatic'] ?? false;

              Widget preview;
              if (mediaType == 'image' && mediaUrl.isNotEmpty) {
                preview = ClipRRect(
                  borderRadius: BorderRadius.circular(50),
                  child: Image.network(mediaUrl, fit: BoxFit.cover, width: 70, height: 70),
                );
              } else if (mediaType == 'video' && mediaUrl.isNotEmpty) {
                preview = Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(50),
                    image: DecorationImage(
                      image: NetworkImage(mediaUrl),
                      fit: BoxFit.cover,
                    ),
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.white),
                );
              } else if (mediaType == 'text') {
                preview = Container(
                  width: 70,
                  height: 70,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: const Icon(Icons.text_fields, color: Colors.white),
                );
              } else {
                preview = const Icon(Icons.broken_image);
              }

              return GestureDetector(
                onTap: () {
                  if (isStatic) {
                    // Open dummy story viewer for static stories
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text('Static Story by $ownerId'),
                        content: mediaType == 'text'
                            ? Text('This is a static text story.')
                            : Image.network(mediaUrl),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                    );
                  } else {
                    // Open real Firebase story
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StoryViewerScreen(
                          storyId: index.toString(),
                          storyData: data,
                        ),
                      ),
                    );
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      preview,
                      const SizedBox(height: 4),
                      Text(
                        ownerId,
                        style: const TextStyle(fontSize: 12),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
