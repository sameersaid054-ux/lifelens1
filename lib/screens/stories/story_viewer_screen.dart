// lib/screens/stories/story_viewer_screen.dart
// ignore_for_file: prefer_final_fields

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:video_player/video_player.dart';

class StoryViewerScreen extends StatefulWidget {
  // Original parameters
  final List<QueryDocumentSnapshot>? stories;
  final int initialIndex;

  // New optional parameters for single-story mode
  final String? storyId;
  final Map<String, dynamic>? storyData;

  const StoryViewerScreen({
    super.key,
    this.stories,
    this.initialIndex = 0,
    this.storyId,
    this.storyData,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> {
  late PageController _pageController;
  int _currentIndex = 0;
  VideoPlayerController? _videoController;
  Timer? _timer;
  bool _isPaused = false;
  final currentUserId = FirebaseAuth.instance.currentUser?.uid;

  static const storyDurationImage = Duration(seconds: 5);

  // Internal list to handle both modes
  late List<_StoryWrapper> _storyList;

  @override
  void initState() {
    super.initState();

    // Prepare the story list based on input
    if (widget.stories != null && widget.stories!.isNotEmpty) {
      // Multiple stories mode (original)
      _storyList = widget.stories!
          .map((doc) => _StoryWrapper(id: doc.id, data: doc.data() as Map<String, dynamic>))
          .toList();
    } else if (widget.storyId != null && widget.storyData != null) {
      // Single story mode (new)
      _storyList = [
        _StoryWrapper(id: widget.storyId!, data: widget.storyData!)
      ];
    } else {
      _storyList = [];
    }

    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);

    if (_storyList.isNotEmpty) {
      _loadStoryAtIndex(_currentIndex);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _videoController?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _loadStoryAtIndex(int index) {
    _timer?.cancel();
    _videoController?.dispose();
    _videoController = null;

    if (_storyList.isEmpty || index >= _storyList.length) return;

    final storyDoc = _storyList[index];
    final data = storyDoc.data;
    final mediaType = data['mediaType'] as String? ?? 'image';

    // Mark as viewed
    _markStoryViewed(storyDoc.id);

    if (mediaType == 'video') {
      final url = data['mediaUrl'] as String? ?? '';
      _videoController = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          setState(() {});
          if (!_isPaused) {
            _videoController?.play();
          }
          _startTimer(_videoController?.value.duration ?? storyDurationImage);
        });
    } else {
      _startTimer(storyDurationImage);
    }
  }

  void _startTimer(Duration duration) {
    _timer?.cancel();
    _timer = Timer(duration, _nextStory);
  }

  void _nextStory() {
    if (_currentIndex < _storyList.length - 1) {
      _currentIndex++;
      _pageController.animateToPage(
        _currentIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _loadStoryAtIndex(_currentIndex);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previousStory() {
    if (_currentIndex > 0) {
      _currentIndex--;
      _pageController.animateToPage(
        _currentIndex,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
      _loadStoryAtIndex(_currentIndex);
    } else {
      Navigator.of(context).pop();
    }
  }

  void _markStoryViewed(String storyId) {
    if (currentUserId == null) return;
    FirebaseFirestore.instance.collection('stories').doc(storyId).update({
      'viewers': FieldValue.arrayUnion([currentUserId])
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_storyList.isEmpty) {
      return const Scaffold(
        body: Center(child: Text('No stories to view')),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        itemCount: _storyList.length,
        onPageChanged: (index) {
          _currentIndex = index;
          _loadStoryAtIndex(index);
        },
        itemBuilder: (context, index) {
          final data = _storyList[index].data;
          final mediaType = data['mediaType'] as String? ?? 'image';
          final mediaUrl = data['mediaUrl'] as String? ?? '';
          final bgColor = Color(data['backgroundColor'] ?? 0xFF000000);

          if (mediaType == 'image') {
            return GestureDetector(
              onTapUp: (details) {
                final dx = details.localPosition.dx;
                final width = MediaQuery.of(context).size.width;
                if (dx < width / 3) {
                  _previousStory();
                } else {
                  _nextStory();
                }
              },
              child: Image.network(mediaUrl, fit: BoxFit.cover, width: double.infinity, height: double.infinity),
            );
          } else if (mediaType == 'video') {
            return GestureDetector(
              onTapUp: (details) {
                final dx = details.localPosition.dx;
                final width = MediaQuery.of(context).size.width;
                if (dx < width / 3) {
                  _previousStory();
                } else {
                  _nextStory();
                }
              },
              child: _videoController != null && _videoController!.value.isInitialized
                  ? AspectRatio(
                      aspectRatio: _videoController!.value.aspectRatio,
                      child: VideoPlayer(_videoController!),
                    )
                  : const Center(child: CircularProgressIndicator()),
            );
          } else if (mediaType == 'text') {
            return GestureDetector(
              onTapUp: (details) {
                final dx = details.localPosition.dx;
                final width = MediaQuery.of(context).size.width;
                if (dx < width / 3) {
                  _previousStory();
                } else {
                  _nextStory();
                }
              },
              child: Container(
                color: bgColor,
                alignment: Alignment.center,
                child: const Text(
                  'Text Story',
                  style: TextStyle(color: Colors.white, fontSize: 28),
                ),
              ),
            );
          } else {
            return const Center(child: Text('Unsupported story type'));
          }
        },
      ),
    );
  }
}

// Wrapper to unify both QueryDocumentSnapshot and manual data
class _StoryWrapper {
  final String id;
  final Map<String, dynamic> data;
  _StoryWrapper({required this.id, required this.data});
}
