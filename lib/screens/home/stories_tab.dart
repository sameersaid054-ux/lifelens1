// ignore_for_file: deprecated_member_use, unused_element, unused_import

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StoriesTab extends StatefulWidget {
  const StoriesTab({super.key});

  @override
  State<StoriesTab> createState() => StoriesTabState();
}

class StoriesTabState extends State<StoriesTab> with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  bool _isActive = true;
  bool _isAppInBackground = false;

  final List<Map<String, dynamic>> _dummyVideos = [
    {
      'videoUrl': 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4',
      'username': 'Romain Mayambi',
      'profileImage': 'https://randomuser.me/api/portraits/men/32.jpg',
      'description': 'Discover new horizons with Creator Session - Pushing Boundaries.',
      'likes': 1245,
      'comments': 345,
      'music': 'Original Audio - Romain',
      'isFollowing': false,
      'isLiked': false,
    },
    {
      'videoUrl': 'https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4',
      'username': 'Anna Belle',
      'profileImage': 'https://randomuser.me/api/portraits/women/45.jpg',
      'description': 'Exploring nature with a vibrant twist. Stay tuned!',
      'likes': 800,
      'comments': 120,
      'music': 'Original Audio - Anna',
      'isFollowing': true,
      'isLiked': true,
    },
  ];

  List<Map<String, dynamic>> _videos = [];
  final Map<int, VideoPlayerController> _controllers = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    try {
      final snapshot = await FirebaseFirestore.instance.collection('posts').get();
      if (snapshot.docs.isNotEmpty) {
        _videos = snapshot.docs.map((doc) => {
              'videoUrl': doc['videoUrl'],
              'username': doc['username'],
              'profileImage': doc['profileImage'],
              'description': doc['description'],
              'likes': doc['likes'],
              'comments': doc['comments'],
              'music': doc['music'],
              'isFollowing': doc['isFollowing'] ?? false,
              'isLiked': doc['isLiked'] ?? false,
            }).toList();
      } else {
        _videos = _dummyVideos;
      }
    } catch (e) {
      _videos = _dummyVideos;
    }
    if (_videos.isNotEmpty) {
      await _initializeVideo(0);
    }
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        _isAppInBackground = true;
        _pauseAllVideos();
        break;
      case AppLifecycleState.resumed:
        _isAppInBackground = false;
        if (_isActive) _resumeCurrentVideo();
        break;
      default:
        break;
    }
  }

  Future<void> _initializeVideo(int index) async {
    if (_controllers[index] != null) return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(_videos[index]['videoUrl']));
    await controller.initialize();
    controller.setLooping(true);
    _controllers[index] = controller;
    controller.play();
    if (index + 1 < _videos.length) {
      final nextController = VideoPlayerController.networkUrl(Uri.parse(_videos[index + 1]['videoUrl']));
      await nextController.initialize();
      nextController.setLooping(true);
      _controllers[index + 1] = nextController;
    }
    setState(() {});
  }

  void _pauseAllVideos() {
    _controllers.forEach((key, controller) {
      if (controller.value.isPlaying) controller.pause();
    });
    setState(() {});
  }

  void _resumeCurrentVideo() {
    final currentIndex = _pageController.hasClients ? _pageController.page?.toInt() ?? 0 : 0;
    final controller = _controllers[currentIndex];
    if (controller != null && !controller.value.isPlaying) controller.play();
    setState(() {});
  }

  void _onPageChanged(int index) async {
    _controllers.forEach((key, controller) {
      if (key != index) controller.pause();
    });
    await _initializeVideo(index);
    _controllers[index]?.play();
  }

  void _toggleLike(int index) {
    setState(() {
      if (_videos[index]['isLiked']) {
        _videos[index]['likes'] -= 1;
      } else {
        _videos[index]['likes'] += 1;
      }
      _videos[index]['isLiked'] = !_videos[index]['isLiked'];
    });
  }

  void _toggleFollow(int index) {
    setState(() {
      _videos[index]['isFollowing'] = !_videos[index]['isFollowing'];
    });
  }

  double _getVideoProgress(int index) {
    final controller = _controllers[index];
    if (controller != null && controller.value.isInitialized) {
      return controller.value.position.inMilliseconds / controller.value.duration.inMilliseconds;
    }
    return 0.0;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controllers.forEach((key, controller) => controller.dispose());
    _pageController.dispose();
    super.dispose();
  }

  void onTabDeactivated() {
    _isActive = false;
    _pauseAllVideos();
  }

  void onTabActivated() {
    _isActive = true;
    if (!_isAppInBackground) _resumeCurrentVideo();
  }

  @override
  Widget build(BuildContext context) {
    if (_videos.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: _videos.length,
        onPageChanged: _onPageChanged,
        itemBuilder: (context, index) {
          final video = _videos[index];
          final controller = _controllers[index];

          return Stack(
            children: [
              controller != null && controller.value.isInitialized
                  ? GestureDetector(
                      onTap: () {
                        controller.value.isPlaying ? controller.pause() : controller.play();
                        setState(() {});
                      },
                      child: SizedBox.expand(
                        child: FittedBox(
                          fit: BoxFit.cover,
                          child: SizedBox(
                            width: controller.value.size.width,
                            height: controller.value.size.height,
                            child: VideoPlayer(controller),
                          ),
                        ),
                      ),
                    )
                  : const Center(child: CircularProgressIndicator()),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(
                  value: _getVideoProgress(index),
                  backgroundColor: Colors.white.withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  minHeight: 2,
                ),
              ),
              Positioned(
                left: 12,
                bottom: 60,
                right: 80,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundImage: NetworkImage(video['profileImage']),
                          radius: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(video['username'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () => _toggleFollow(index),
                          style: TextButton.styleFrom(
                            backgroundColor: video['isFollowing'] ? Colors.grey : Colors.red,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          ),
                          child: Text(
                            video['isFollowing'] ? 'Following' : 'Follow',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(video['description'], style: const TextStyle(color: Colors.white)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.music_note, color: Colors.white, size: 16),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(video['music'], style: const TextStyle(color: Colors.white, fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 12,
                bottom: 150,
                child: Column(
                  children: [
                    IconButton(
                      icon: Icon(
                        video['isLiked'] ? Icons.favorite : Icons.favorite_border,
                        color: video['isLiked'] ? Colors.red : Colors.white,
                        size: 30,
                      ),
                      onPressed: () => _toggleLike(index),
                    ),
                    Text('${video['likes']}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    const SizedBox(height: 20),
                    IconButton(
                      icon: const Icon(Icons.comment, color: Colors.white, size: 30),
                      onPressed: () {},
                    ),
                    Text('${video['comments']}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    const SizedBox(height: 20),
                    IconButton(
                      icon: const Icon(Icons.share, color: Colors.white, size: 30),
                      onPressed: () {},
                    ),
                    const SizedBox(height: 20),
                    IconButton(
                      icon: Icon(
                        controller != null && controller.value.volume > 0 ? Icons.volume_up : Icons.volume_off,
                        color: Colors.white,
                        size: 30,
                      ),
                      onPressed: () {
                        if (controller != null) {
                          setState(() {
                            controller.setVolume(controller.value.volume > 0 ? 0 : 1);
                          });
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
