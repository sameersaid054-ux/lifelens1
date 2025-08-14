import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String currentUserId;

  const UserProfileScreen({
    super.key,
    required this.userId,
    required this.currentUserId,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

enum FriendStatus {
  friends,
  requestSent,
  notFriends,
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late Future<int> _friendsCountFuture;
  FriendStatus _friendStatus = FriendStatus.notFriends;

  int _selectedTabIndex = 0;

  String _fullName = 'Loading...';

  @override
  void initState() {
    super.initState();
    _friendsCountFuture = _fetchFriendsCount();
    _determineFriendStatus();
    _fetchUserFullName();
  }

  Future<void> _fetchUserFullName() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .get();

    if (userDoc.exists) {
      final data = userDoc.data()!;
      final firstName = data['firstName'] ?? '';
      final lastName = data['lastName'] ?? '';
      if (!mounted) return;
      setState(() {
        _fullName = ('$firstName $lastName').trim();
        if (_fullName.isEmpty) {
          _fullName = 'Unknown User';
        }
      });
    } else {
      if (!mounted) return;
      setState(() {
        _fullName = 'Unknown User';
      });
    }
  }

  Future<void> _determineFriendStatus() async {
    final currentUserDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.currentUserId)
        .get();

    if (!currentUserDoc.exists) {
      if (!mounted) return;
      setState(() {
        _friendStatus = FriendStatus.notFriends;
      });
      return;
    }

    final data = currentUserDoc.data() ?? {};

    final List<dynamic> friends = data['friends'] ?? [];
    final Map<String, dynamic> friendRequests = Map<String, dynamic>.from(data['friendRequests'] ?? {});
    final List<dynamic> outgoing = friendRequests['outgoing'] ?? [];

    if (!mounted) return;
    if (friends.contains(widget.userId)) {
      setState(() {
        _friendStatus = FriendStatus.friends;
      });
    } else if (outgoing.contains(widget.userId)) {
      setState(() {
        _friendStatus = FriendStatus.requestSent;
      });
    } else {
      setState(() {
        _friendStatus = FriendStatus.notFriends;
      });
    }
  }

  Future<int> _fetchFriendsCount() async {
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(widget.userId).get();
    final data = userDoc.data() ?? {};
    final List<dynamic> friends = data['friends'] ?? [];
    return friends.length;
  }

  Future<void> _sendFriendRequest() async {
    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(widget.currentUserId);
    final targetUserRef = FirebaseFirestore.instance.collection('users').doc(widget.userId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final currentUserSnap = await transaction.get(currentUserRef);
      final targetUserSnap = await transaction.get(targetUserRef);

      final currentUserData = currentUserSnap.data() ?? {};
      final targetUserData = targetUserSnap.data() ?? {};

      List<dynamic> currentOutgoing = currentUserData['friendRequests']?['outgoing'] ?? [];
      List<dynamic> targetIncoming = targetUserData['friendRequests']?['incoming'] ?? [];

      if (!currentOutgoing.contains(widget.userId)) {
        currentOutgoing = List.from(currentOutgoing)..add(widget.userId);
      }
      if (!targetIncoming.contains(widget.currentUserId)) {
        targetIncoming = List.from(targetIncoming)..add(widget.currentUserId);
      }

      transaction.update(currentUserRef, {
        'friendRequests.outgoing': currentOutgoing,
      });

      transaction.update(targetUserRef, {
        'friendRequests.incoming': targetIncoming,
      });
    });

    if (!mounted) return;

    setState(() {
      _friendStatus = FriendStatus.requestSent;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Friend request sent')),
    );
  }

  Future<void> _unfriend() async {
    final currentUserRef = FirebaseFirestore.instance.collection('users').doc(widget.currentUserId);
    final targetUserRef = FirebaseFirestore.instance.collection('users').doc(widget.userId);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final currentUserSnap = await transaction.get(currentUserRef);
      final targetUserSnap = await transaction.get(targetUserRef);

      final currentUserData = currentUserSnap.data() ?? {};
      final targetUserData = targetUserSnap.data() ?? {};

      List<dynamic> currentFriends = currentUserData['friends'] ?? [];
      List<dynamic> targetFriends = targetUserData['friends'] ?? [];

      currentFriends = List.from(currentFriends)..remove(widget.userId);
      targetFriends = List.from(targetFriends)..remove(widget.currentUserId);

      transaction.update(currentUserRef, {'friends': currentFriends});
      transaction.update(targetUserRef, {'friends': targetFriends});
    });

    if (!mounted) return;

    setState(() {
      _friendStatus = FriendStatus.notFriends;
      _friendsCountFuture = _fetchFriendsCount();
    });
  }

  void _onTabSelected(int index) {
    setState(() {
      _selectedTabIndex = index;
    });
  }

  Widget _buildTabContent() {
    switch (_selectedTabIndex) {
      case 0:
        return _photosTab();
      case 1:
        return _videosTab();
      case 2:
        return _postsTab();
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _photosTab() {
    return Center(
      child: Text(
        'Photos tab content',
        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
      ),
    );
  }

  Widget _videosTab() {
    return Center(
      child: Text(
        'Videos tab content',
        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
      ),
    );
  }

  Widget _postsTab() {
    return Column(
      children: [
        _postCard(
          username: _fullName,
          timeAgo: "2 hours ago",
          text:
              "Golden hour captures from my recent hike. The views were absolutely breathtaking!",
          imageUrl:
              "https://images.unsplash.com/photo-1506744038136-46273834b3fb",
          likes: 128,
          comments: 15,
          shares: 5,
        ),
        _postCard(
          username: _fullName,
          timeAgo: "1 day ago",
          text:
              "Exploring the vibrant street art district. Every corner tells a story.",
          imageUrl:
              "https://images.unsplash.com/photo-1501594907352-04cda38ebc29",
          likes: 92,
          comments: 8,
          shares: 3,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance.collection('users').doc(widget.userId).get(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(child: Text('User not found.'));
          }

          final userData = userSnapshot.data!.data() as Map<String, dynamic>;

          return FutureBuilder<int>(
            future: _friendsCountFuture,
            builder: (context, friendsCountSnapshot) {
              final friendsCount = friendsCountSnapshot.data ?? 0;

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundImage: userData['profileImage'] != null &&
                                    userData['profileImage'].isNotEmpty
                                ? NetworkImage(userData['profileImage'])
                                : null,
                            child: userData['profileImage'] == null ||
                                    userData['profileImage'].isEmpty
                                ? const Icon(Icons.person, size: 50)
                                : null,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _fullName,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            userData['bio'] ?? '',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 15),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Column(
                                children: [
                                  Text(
                                    friendsCount.toString(),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                  const Text(
                                    "Friends",
                                    style: TextStyle(fontSize: 14),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 40),
                              Column(
                                children: const [
                                  Text(
                                    "0",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                  Text(
                                    "Mutual Friends",
                                    style: TextStyle(fontSize: 14),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_friendStatus == FriendStatus.friends)
                                PopupMenuButton<String>(
                                  onSelected: (value) {
                                    if (value == 'Unfriend') {
                                      _unfriend();
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'Unfollow',
                                      child: Text('Unfollow'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'Unfriend',
                                      child: Text('Unfriend'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'Favorite',
                                      child: Text('Favorite'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'Follow',
                                      child: Text('Follow'),
                                    ),
                                  ],
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.grey[300],
                                      foregroundColor: Colors.black,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                    ),
                                    onPressed: () {},
                                    icon: const Icon(Icons.check),
                                    label: const Text('Friends'),
                                  ),
                                )
                              else if (_friendStatus == FriendStatus.requestSent)
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.grey,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  onPressed: null,
                                  icon: const Icon(Icons.hourglass_top),
                                  label: const Text('Pending'),
                                )
                              else
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.blue,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  onPressed: _sendFriendRequest,
                                  icon: const Icon(Icons.person_add),
                                  label: const Text('Add Friend'),
                                ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  side: const BorderSide(color: Colors.grey),
                                ),
                                onPressed: () {
                                  // Message logic here
                                },
                                icon: const Icon(Icons.message),
                                label: const Text('Message'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const Divider(thickness: 0.8),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          _tabButton("Photos", 0),
                          _tabButton("Videos", 1),
                          _tabButton("Posts", 2),
                        ],
                      ),
                    ),

                    const SizedBox(height: 15),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _buildTabContent(),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _tabButton(String title, int index) {
    final isActive = _selectedTabIndex == index;
    return Expanded(
      child: TextButton(
        onPressed: () => _onTabSelected(index),
        style: TextButton.styleFrom(
          backgroundColor: isActive ? Colors.blue : Colors.transparent,
          foregroundColor: isActive ? Colors.white : Colors.black,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(title),
      ),
    );
  }

  Widget _postCard({
    required String username,
    required String timeAgo,
    required String text,
    required String imageUrl,
    required int likes,
    required int comments,
    required int shares,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 0),
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(radius: 20),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(username,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(timeAgo,
                          style:
                              const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                  const Spacer(),
                  const Icon(Icons.more_horiz),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.network(imageUrl, fit: BoxFit.cover),
              ),
              const SizedBox(height: 10),
              Text(text),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.favorite_border, size: 18, color: Colors.grey[700]),
                  const SizedBox(width: 4),
                  Text(likes.toString()),
                  const SizedBox(width: 16),
                  Icon(Icons.comment_outlined,
                      size: 18, color: Colors.grey[700]),
                  const SizedBox(width: 4),
                  Text(comments.toString()),
                  const SizedBox(width: 16),
                  Icon(Icons.share, size: 18, color: Colors.grey[700]),
                  const SizedBox(width: 4),
                  Text(shares.toString()),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
