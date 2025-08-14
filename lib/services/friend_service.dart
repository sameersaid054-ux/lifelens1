import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FriendService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String get currentUid => _auth.currentUser!.uid;

  // 🚀 Sync local contacts and match them with registered users
  Future<List<Map<String, dynamic>>> discoverFriendsFromContacts({
    required Set<String> phones,
    required Set<String> emails,
  }) async {
    final matchedUsers = <Map<String, dynamic>>[];

    final userQuery = await _firestore.collection('users').get();

    for (var doc in userQuery.docs) {
      final data = doc.data();
      final uid = doc.id;
      final phone = data['phoneNumber']?.replaceAll(RegExp(r'\D'), '') ?? '';
      final email = data['email']?.toLowerCase() ?? '';

      if (uid == currentUid) continue; // skip self

      final isPhoneMatch = phones.contains(phone);
      final isEmailMatch = emails.contains(email);

      if (isPhoneMatch || isEmailMatch) {
        matchedUsers.add({...data, 'uid': uid});
      }
    }

    return matchedUsers;
  }

  // ✅ Send a friend request
  Future<void> sendFriendRequest(String targetUid) async {
    final userRef = _firestore.collection('users').doc(currentUid);
    final targetRef = _firestore.collection('users').doc(targetUid);

    await _firestore.runTransaction((txn) async {
      final userSnap = await txn.get(userRef);
      final targetSnap = await txn.get(targetRef);

      final outgoing = List<String>.from(userSnap.data()?['friendRequests']['outgoing'] ?? []);
      final incoming = List<String>.from(targetSnap.data()?['friendRequests']['incoming'] ?? []);
      final alreadyFriends = List<String>.from(userSnap.data()?['friends'] ?? []).contains(targetUid);

      if (!outgoing.contains(targetUid) && !alreadyFriends) {
        outgoing.add(targetUid);
        incoming.add(currentUid);

        txn.update(userRef, {
          'friendRequests.outgoing': outgoing,
        });

        txn.update(targetRef, {
          'friendRequests.incoming': incoming,
        });
      }
    });
  }

  // ✅ Accept a friend request
  Future<void> acceptFriendRequest(String requesterUid) async {
    final userRef = _firestore.collection('users').doc(currentUid);
    final requesterRef = _firestore.collection('users').doc(requesterUid);

    await _firestore.runTransaction((txn) async {
      final userSnap = await txn.get(userRef);
      final requesterSnap = await txn.get(requesterRef);

      final incoming = List<String>.from(userSnap.data()?['friendRequests']['incoming'] ?? []);
      final requesterOutgoing = List<String>.from(requesterSnap.data()?['friendRequests']['outgoing'] ?? []);

      final userFriends = List<String>.from(userSnap.data()?['friends'] ?? []);
      final requesterFriends = List<String>.from(requesterSnap.data()?['friends'] ?? []);

      if (incoming.contains(requesterUid)) {
        incoming.remove(requesterUid);
        requesterOutgoing.remove(currentUid);

        userFriends.add(requesterUid);
        requesterFriends.add(currentUid);

        txn.update(userRef, {
          'friendRequests.incoming': incoming,
          'friends': userFriends,
        });

        txn.update(requesterRef, {
          'friendRequests.outgoing': requesterOutgoing,
          'friends': requesterFriends,
        });
      }
    });
  }

  // ❌ Decline a friend request
  Future<void> declineFriendRequest(String requesterUid) async {
    final userRef = _firestore.collection('users').doc(currentUid);
    final requesterRef = _firestore.collection('users').doc(requesterUid);

    await _firestore.runTransaction((txn) async {
      final userSnap = await txn.get(userRef);
      final requesterSnap = await txn.get(requesterRef);

      final incoming = List<String>.from(userSnap.data()?['friendRequests']['incoming'] ?? []);
      final requesterOutgoing = List<String>.from(requesterSnap.data()?['friendRequests']['outgoing'] ?? []);

      incoming.remove(requesterUid);
      requesterOutgoing.remove(currentUid);

      txn.update(userRef, {
        'friendRequests.incoming': incoming,
      });

      txn.update(requesterRef, {
        'friendRequests.outgoing': requesterOutgoing,
      });
    });
  }

  // ✅ Get friends list
  Future<List<Map<String, dynamic>>> getFriends() async {
    final userSnap = await _firestore.collection('users').doc(currentUid).get();
    final friendIds = List<String>.from(userSnap.data()?['friends'] ?? []);

    final friends = <Map<String, dynamic>>[];

    for (var uid in friendIds) {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        friends.add({...doc.data()!, 'uid': uid});
      }
    }

    return friends;
  }

  // ✅ Get friend requests
  Future<Map<String, List<Map<String, dynamic>>>> getFriendRequests() async {
    final userSnap = await _firestore.collection('users').doc(currentUid).get();
    final incomingIds = List<String>.from(userSnap.data()?['friendRequests']['incoming'] ?? []);
    final outgoingIds = List<String>.from(userSnap.data()?['friendRequests']['outgoing'] ?? []);

    final incoming = <Map<String, dynamic>>[];
    final outgoing = <Map<String, dynamic>>[];

    for (var uid in incomingIds) {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        incoming.add({...doc.data()!, 'uid': uid});
      }
    }

    for (var uid in outgoingIds) {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        outgoing.add({...doc.data()!, 'uid': uid});
      }
    }

    return {
      'incoming': incoming,
      'outgoing': outgoing,
    };
  }

  // ✅ Remove friend
  Future<void> removeFriend(String friendUid) async {
    final userRef = _firestore.collection('users').doc(currentUid);
    final friendRef = _firestore.collection('users').doc(friendUid);

    await _firestore.runTransaction((txn) async {
      final userSnap = await txn.get(userRef);
      final friendSnap = await txn.get(friendRef);

      final userFriends = List<String>.from(userSnap.data()?['friends'] ?? []);
      final friendFriends = List<String>.from(friendSnap.data()?['friends'] ?? []);

      userFriends.remove(friendUid);
      friendFriends.remove(currentUid);

      txn.update(userRef, {
        'friends': userFriends,
      });

      txn.update(friendRef, {
        'friends': friendFriends,
      });
    });
  }
}
