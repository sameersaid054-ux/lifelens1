// ignore_for_file: use_build_context_synchronously, unused_element

import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProfileScreen extends StatefulWidget {
  final String uid;
  const ProfileScreen({super.key, required this.uid});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _firestore = FirebaseFirestore.instance;
  final _picker = ImagePicker();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _bioController = TextEditingController();

  bool _isEditing = false;
  bool _isUploadingImage = false;
  double _uploadProgress = 0.0;
  bool _initialized = false;

  File? _newProfileImageFile;

  final supabase = Supabase.instance.client;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _pickProfileImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (pickedFile == null) return;

    setState(() {
      _newProfileImageFile = File(pickedFile.path);
    });
  }

  Future<String?> _uploadProfileImage(File file) async {
    try {
    setState(() {
      _isUploadingImage = true;
      _uploadProgress = 0.0;
    });

    final fileName = 'profile_pictures/${widget.uid}.jpg';
    
    // Upload file to Supabase storage
    await supabase.storage.from('avatars').upload(fileName, file);

    setState(() {
      _isUploadingImage = false;
    });

    // Get the public URL of the uploaded file
    final publicUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
    return publicUrl;
  } catch (e) {
    setState(() {
      _isUploadingImage = false;
    });
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    return null;
  }
  }

  Future<void> _saveProfileChanges(DocumentSnapshot userDoc) async {
    String? photoUrl = userDoc['avatar'] ?? userDoc['photoUrl'];
    if (_newProfileImageFile != null) {
      final uploadedUrl = await _uploadProfileImage(_newProfileImageFile!);
      if (uploadedUrl != null) {
        photoUrl = uploadedUrl;
      }
    }

    await _firestore.collection('users').doc(widget.uid).update({
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'bio': _bioController.text.trim(),
      'avatar': photoUrl,
    });

    setState(() {
      _isEditing = false;
      _newProfileImageFile = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
  }

  @override
  Widget build(BuildContext context) {
    final userDocRef = _firestore.collection('users').doc(widget.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: userDocRef.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('User data not found'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          // Initialize controllers only once
          if (!_initialized) {
            _firstNameController.text = data['firstName'] ?? '';
            _lastNameController.text = data['lastName'] ?? '';
            _bioController.text = data['bio'] ?? '';
            _initialized = true;
          }

          String fullName = '${_firstNameController.text} ${_lastNameController.text}'.trim();

          return SingleChildScrollView(
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Container(
                      height: 160,
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: NetworkImage(
                            data['headerImageUrl'] ??
                                'https://images.unsplash.com/photo-1506744038136-46273834b3fb?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60',
                          ),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Container(
                      height: 120,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white70, Colors.white],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 16,
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.blue[100],
                        backgroundImage: _newProfileImageFile != null
                            ? FileImage(_newProfileImageFile!)
                            : (data['avatar'] != null
                                ? NetworkImage(data['avatar'])
                                : null) as ImageProvider<Object>?,
                        child: (data['avatar'] == null && _newProfileImageFile == null)
                            ? const Icon(Icons.person, size: 48, color: Colors.white)
                            : null,
                      ),
                    ),
                    if (_isEditing)
                      Positioned(
                        bottom: 0,
                        right: MediaQuery.of(context).size.width / 2 - 40,
                        child: InkWell(
                          onTap: _pickProfileImage,
                          child: CircleAvatar(
                            radius: 20,
                            backgroundColor: Colors.blue,
                            child: const Icon(Icons.camera_alt, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 48),
                if (_isEditing) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: TextField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(labelText: 'First Name'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: TextField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(labelText: 'Last Name'),
                    ),
                  ),
                ] else ...[
                  Text(
                    fullName.isNotEmpty ? fullName : 'No Name',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: TextField(
                    controller: _bioController,
                    enabled: _isEditing,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'No bio available.',
                    ),
                    style: const TextStyle(color: Colors.black54),
                    textAlign: TextAlign.center,
                  ),
                ),
                if (_isUploadingImage)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: LinearProgressIndicator(value: _uploadProgress),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed: _isUploadingImage
                            ? null
                            : () async {
                                if (_isEditing) {
                                  final snap = await userDocRef.get();
                                  await _saveProfileChanges(snap);
                                } else {
                                  setState(() => _isEditing = true);
                                }
                              },
                        child: Text(_isEditing ? 'Save' : 'Edit Profile'),
                      ),
                      const SizedBox(width: 16),
                      OutlinedButton(onPressed: () {}, child: const Text('Add Story')),
                    ],
                  ),
                ),

                // Friends Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Text('Friends', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      TextButton(onPressed: () {}, child: const Text('See All')),
                    ],
                  ),
                ),
                SizedBox(
                  height: 72,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: const [
                      _FriendAvatar(name: 'Alice', color: Colors.pinkAccent),
                      _FriendAvatar(name: 'Bob', color: Colors.deepPurpleAccent),
                      _FriendAvatar(name: 'Charlie', color: Colors.lightGreen),
                      _FriendAvatar(name: 'Diana', color: Colors.tealAccent),
                    ],
                  ),
                ),

                // Recent Posts Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  child: Row(
                    children: const [
                      Text('Recent Posts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                ),
                SizedBox(
                  height: 300,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: const [
                      _PostCard(
                        username: 'Sophia Chen',
                        timeAgo: '2 hours ago',
                        content:
                            'What an incredible sunset view from the beach! Nature always puts on the best show. Feeling grateful for these quiet moments. #SunsetLover #BeachVibes #LifeLensMoments',
                        imageUrl:
                            'https://images.unsplash.com/photo-1506744038136-46273834b3fb?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60',
                        likes: 125,
                        comments: 18,
                        shares: 5,
                      ),
                      _PostCard(
                        username: 'Sophia Chen',
                        timeAgo: 'Yesterday',
                        content:
                            'Just finished a productive day at the office! So much progress made. Ready for a relaxing evening. #WorkLife #Productivity #OfficeViews',
                        likes: 88,
                        comments: 12,
                        shares: 3,
                      ),
                    ],
                  ),
                ),

                // About Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Text('About', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      TextButton(onPressed: () {}, child: const Text('Edit')),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      _AboutRow(icon: Icons.camera_alt, text: 'Photography Enthusiast'),
                      _AboutRow(icon: Icons.location_on, text: 'Lives in San Francisco, CA'),
                      _AboutRow(icon: Icons.calendar_today, text: 'Joined LifeLens in May 2021'),
                    ],
                  ),
                ),

                // Photos Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Text('Photos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      TextButton(onPressed: () {}, child: const Text('See All Photos')),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1494526585095-c41746248156?ixlib=rb-4.0.3&auto=format&fit=crop&w=400&q=60'),
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1506744038136-46273834b3fb?ixlib=rb-4.0.3&auto=format&fit=crop&w=400&q=60'),
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1490645935967-10de6ba17061?ixlib=rb-4.0.3&auto=format&fit=crop&w=400&q=60'),
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1508214751196-bcfd4ca60f91?ixlib=rb-4.0.3&auto=format&fit=crop&w=400&q=60'),
                    ],
                  ),
                ),

                // Videos Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      const Text('Videos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      const Spacer(),
                      TextButton(onPressed: () {}, child: const Text('See All Videos')),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: const [
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1506744038136-46273834b3fb?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60'),
                      SizedBox(height: 8),
                      _PhotoThumbnail(
                          imageUrl:
                              'https://images.unsplash.com/photo-1508214751196-bcfd4ca60f91?ixlib=rb-4.0.3&auto=format&fit=crop&w=800&q=60'),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FriendAvatar extends StatelessWidget {
  final String name;
  final Color color;
  const _FriendAvatar({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          CircleAvatar(radius: 24, backgroundColor: color),
          const SizedBox(height: 4),
          Text(name, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  final String username;
  final String timeAgo;
  final String content;
  final String? imageUrl;
  final int likes;
  final int comments;
  final int shares;

  const _PostCard({
    required this.username,
    required this.timeAgo,
    required this.content,
    this.imageUrl,
    required this.likes,
    required this.comments,
    required this.shares,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(radius: 16, backgroundColor: Colors.blue[100]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    username,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(timeAgo, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(width: 8),
                const Icon(Icons.more_horiz),
              ],
            ),
            const SizedBox(height: 8),
            Text(content),
            if (imageUrl != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(imageUrl!, fit: BoxFit.cover),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.thumb_up_alt_outlined, size: 18, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('$likes'),
                const SizedBox(width: 16),
                Icon(Icons.comment_outlined, size: 18, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('$comments'),
                const SizedBox(width: 16),
                Icon(Icons.share_outlined, size: 18, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text('$shares'),
              ],
            )
          ],
        ),
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _AboutRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 14)),
        ],
      ),
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  final String imageUrl;
  const _PhotoThumbnail({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        imageUrl,
        width: 90,
        height: 90,
        fit: BoxFit.cover,
      ),
    );
  }
}
