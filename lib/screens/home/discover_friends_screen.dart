import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class DiscoverFriendsScreen extends StatefulWidget {
  const DiscoverFriendsScreen({super.key});

  @override
  State<DiscoverFriendsScreen> createState() => _DiscoverFriendsScreenState();
}

class _DiscoverFriendsScreenState extends State<DiscoverFriendsScreen> {
  List<String> excludedUids = [];
  bool initialLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExcludedUids();
  }

  Future<void> _loadExcludedUids() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUid = currentUser?.uid ?? '';
    final uids = await _getAlreadyFriendsAndPendingUids(currentUid);
    if (mounted) {
      setState(() {
        excludedUids = uids;
        initialLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;
    final currentUid = currentUser?.uid ?? '';

    if (initialLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          "Find Connections",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.black,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('uid', isNotEqualTo: currentUid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          var users = snapshot.data!.docs.where((doc) {
            final uid = doc['uid'] as String;
            return !excludedUids.contains(uid);
          }).toList();

          if (users.isEmpty) {
            return const Center(child: Text('No users found'));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index].data() as Map<String, dynamic>;
              final targetUid = user['uid'];
              final firstName = user['firstName'] ?? '';
              final lastName = user['lastName'] ?? '';
              final displayName = '$firstName $lastName'.trim();

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withAlpha((0.1 * 255).round()),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      )
                    ],
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors
                          .primaries[index % Colors.primaries.length]
                          .shade100,
                    ),
                    title: Text(
                      displayName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 16),
                    ),
                    trailing: _styledButton(
                      text: "Add Friend",
                      bgColor: Colors.blue,
                      textColor: Colors.white,
                      borderColor: Colors.blue,
                      onPressed: () {
                        _sendFriendRequest(currentUid, targetUid);
                      },
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _styledButton({
    required String text,
    required Color bgColor,
    required Color textColor,
    required Color borderColor,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 36,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          foregroundColor: textColor,
          side: BorderSide(color: borderColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        onPressed: onPressed,
        child: Text(
          text,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }

  Future<List<String>> _getAlreadyFriendsAndPendingUids(String currentUid) async {
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(currentUid).get();
    final data = userDoc.data() ?? {};

    List<String> friends = List<String>.from(data['friends'] ?? []);
    List<String> outgoing =
        List<String>.from(data['friendRequests']?['outgoing'] ?? []);
    List<String> incoming =
        List<String>.from(data['friendRequests']?['incoming'] ?? []);

    return [...friends, ...outgoing, ...incoming];
  }

  Future<void> _sendFriendRequest(String fromUid, String toUid) async {
    setState(() {
      excludedUids.add(toUid); // remove instantly from UI
    });

    final fromRef = FirebaseFirestore.instance.collection('users').doc(fromUid);
    final toRef = FirebaseFirestore.instance.collection('users').doc(toUid);

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final fromSnap = await transaction.get(fromRef);
      final toSnap = await transaction.get(toRef);

      final fromData = fromSnap.data() ?? {};
      final toData = toSnap.data() ?? {};

      List<String> fromOutgoing =
          List<String>.from(fromData['friendRequests']?['outgoing'] ?? []);
      List<String> toIncoming =
          List<String>.from(toData['friendRequests']?['incoming'] ?? []);

      if (!fromOutgoing.contains(toUid)) {
        fromOutgoing.add(toUid);
      }
      if (!toIncoming.contains(fromUid)) {
        toIncoming.add(fromUid);
      }

      transaction.update(fromRef, {
        'friendRequests.outgoing': fromOutgoing,
      });
      transaction.update(toRef, {
        'friendRequests.incoming': toIncoming,
      });
    });
  }
}
