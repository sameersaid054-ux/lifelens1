import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../services/friend_service.dart';
import '../utils/notification_util.dart';

class FriendRequestsScreen extends StatefulWidget {
  const FriendRequestsScreen({super.key});


  @override
  State<FriendRequestsScreen> createState() => _FriendRequestsScreenState();
}

class _FriendRequestsScreenState extends State<FriendRequestsScreen> {
  final _friendService = FriendService();
  final String _uid = FirebaseAuth.instance.currentUser!.uid;
  Set<String> _previousRequestIds = {};
  // ignore: unused_field
  List<Map<String, dynamic>> _outgoing = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadOutgoingRequests();
  }

  Future<void> _loadOutgoingRequests() async {
    final result = await _friendService.getFriendRequests();
    if (!mounted) return;
    setState(() {
      _outgoing = result['outgoing'] ?? [];
      _loading = false;
    });
  }

  Future<void> _accept(String requesterUid) async {
    final requesterRef =
        FirebaseFirestore.instance.collection('users').doc(requesterUid);
    final myRef = FirebaseFirestore.instance.collection('users').doc(_uid);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final mySnap = await transaction.get(myRef);
      final requesterSnap = await transaction.get(requesterRef);

      final myData = mySnap.data() ?? {};
      final requesterData = requesterSnap.data() ?? {};

      List<String> myFriends = List<String>.from(myData['friends'] ?? []);
      List<String> requesterFriends =
          List<String>.from(requesterData['friends'] ?? []);

      List<String> myIncoming =
          List<String>.from(myData['friendRequests']?['incoming'] ?? []);
      List<String> requesterOutgoing =
          List<String>.from(requesterData['friendRequests']?['outgoing'] ?? []);

      // Add to friends list
      if (!myFriends.contains(requesterUid)) myFriends.add(requesterUid);
      if (!requesterFriends.contains(_uid)) requesterFriends.add(_uid);

      // Remove from requests
      myIncoming.remove(requesterUid);
      requesterOutgoing.remove(_uid);

      transaction.update(myRef, {
        'friends': myFriends,
        'friendRequests.incoming': myIncoming,
      });

      transaction.update(requesterRef, {
        'friends': requesterFriends,
        'friendRequests.outgoing': requesterOutgoing,
      });
    });

    await _loadOutgoingRequests();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Friend request accepted')),
    );
  }

  Future<void> _decline(String requesterUid) async {
    final requesterRef =
        FirebaseFirestore.instance.collection('users').doc(requesterUid);
    final myRef = FirebaseFirestore.instance.collection('users').doc(_uid);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final mySnap = await transaction.get(myRef);
      final requesterSnap = await transaction.get(requesterRef);

      final myData = mySnap.data() ?? {};
      final requesterData = requesterSnap.data() ?? {};

      List<String> myIncoming =
          List<String>.from(myData['friendRequests']?['incoming'] ?? []);
      List<String> requesterOutgoing =
          List<String>.from(requesterData['friendRequests']?['outgoing'] ?? []);

      myIncoming.remove(requesterUid);
      requesterOutgoing.remove(_uid);

      transaction.update(myRef, {
        'friendRequests.incoming': myIncoming,
      });

      transaction.update(requesterRef, {
        'friendRequests.outgoing': requesterOutgoing,
      });
    });

    await _loadOutgoingRequests();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Friend request declined')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: const Text(
          "Friend Requests",
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadOutgoingRequests,
              child: StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .doc(_uid)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData || snapshot.data?.data() == null) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data =
                      snapshot.data!.data() as Map<String, dynamic>;
                  final incomingIds = List<String>.from(
                      data['friendRequests']?['incoming'] ?? []);
                  final newIds = Set<String>.from(incomingIds);

                  // Play sound if new requests appear
                  if (!_previousRequestIds.containsAll(newIds)) {
                    NotificationUtil.playNotificationSound();
                    _previousRequestIds = newIds;
                  }

                  return ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    children: [
                      const SizedBox(height: 4),
                      const Text(
                        "Incoming Requests",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (incomingIds.isEmpty)
                        const Text("No incoming requests"),
                      ...incomingIds.map((requesterId) {
                        return FutureBuilder<DocumentSnapshot>(
                          future: FirebaseFirestore.instance
                              .collection('users')
                              .doc(requesterId)
                              .get(),
                          builder: (context, userSnapshot) {
                            if (!userSnapshot.hasData ||
                                !userSnapshot.data!.exists) {
                              return const SizedBox.shrink();
                            }

                            final requesterData = userSnapshot.data!.data()
                                as Map<String, dynamic>;
                            final displayName =
                                requesterData['name'] ?? 'Unknown';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: [
                                    BoxShadow(
                                      // Fix deprecated withOpacity here:
                                      color: Colors.grey.withAlpha((0.1 * 255).round()),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2),
                                    )
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  leading: CircleAvatar(
                                    radius: 22,
                                    backgroundColor: Colors.primaries[
                                            displayName.hashCode %
                                                Colors.primaries.length]
                                        .shade100,
                                  ),
                                  title: Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _actionButton(
                                        text: "Accept",
                                        bgColor: Colors.blue,
                                        textColor: Colors.white,
                                        borderColor: Colors.blue,
                                        onPressed: () => _accept(requesterId),
                                      ),
                                      const SizedBox(width: 6),
                                      _actionButton(
                                        text: "Decline",
                                        bgColor: Colors.white,
                                        textColor: Colors.red,
                                        borderColor: Colors.red,
                                        onPressed: () => _decline(requesterId),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      // ignore: unnecessary_to_list_in_spreads
                      }).toList(),
                    ],
                  );
                },
              ),
            ),
    );
  }

  Widget _actionButton({
    required String text,
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 34,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: textColor,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
