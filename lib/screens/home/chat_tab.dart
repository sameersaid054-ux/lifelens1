// ignore_for_file: unnecessary_to_list_in_spreads

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../chat/chat_screen.dart';

/// Main chat tab widget displaying user's chat conversations
class ChatTab extends StatefulWidget {
  const ChatTab({super.key});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> {
  final currentUser = FirebaseAuth.instance.currentUser;

  /// Holds IDs of chats selected by long press (for potential batch actions)
  Set<String> selectedChats = {};

  /// List of current user's friends' user IDs, fetched from Firestore
  List<String> _friendsIds = [];

  /// Cache for private chat other user names, keyed by chatId
  final Map<String, String> _privateChatNamesCache = {};

  @override
  void initState() {
    super.initState();
    _fetchFriendsIds();
  }

  /// Fetch friends' user IDs from Firestore user document
  Future<void> _fetchFriendsIds() async {
    if (currentUser == null) return;

    final doc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
    final data = doc.data();

    // Extract friends list safely and update state
    if (data != null && data['friends'] is List) {
      setState(() {
        _friendsIds = List<String>.from(data['friends'].whereType<String>());
      });
    }
  }

  /// Stream to listen to all chats where current user is a participant, sorted by last message time descending
  Stream<QuerySnapshot> _allChatsStream() {
    if (currentUser == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: currentUser!.uid)
        .orderBy('lastMessageTime', descending: true)
        .snapshots();
  }

  /// Navigate to screen for creating a new group chat
  void _showCreateGroupScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateGroupScreen()),
    );
  }

  /// Navigate to screen for selecting a friend to start a private chat with
  void _startPrivateChat() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SelectFriendScreen()),
    );
  }

  /// Determine if a chat corresponds to a friend (not a group or stranger)
  bool _isChatWithFriend(Map<String, dynamic> chatData) {
    // If chat is a group, always true
    if (chatData['isGroup'] == true) {
      return true;
    }

    // Ensure participants field is a list
    if (chatData['participants'] is! List) return false;

    // Extract participant IDs
    final participants = List<String>.from(
        (chatData['participants'] as List).whereType<String>());

    // Private chat must have exactly two participants
    if (participants.length != 2) return false;

    // Identify the other user (not current user)
    final otherUserId = participants.firstWhere(
      (id) => id != currentUser!.uid,
      orElse: () => '',
    );

    // Validate other user ID
    if (otherUserId.isEmpty || otherUserId == currentUser!.uid) return false;

    // Confirm that the other user is in current user's friends list
    return _friendsIds.contains(otherUserId);
  }

  /// Fetch the other participant's full name (first + last) for private chat and cache it
  Future<String> _fetchOtherUserNameForChat(Map<String, dynamic> chatData, String chatId) async {
    if (_privateChatNamesCache.containsKey(chatId)) {
      return _privateChatNamesCache[chatId]!;
    }

    if (chatData['participants'] is! List) return 'Chat';

    final participants = List<String>.from((chatData['participants'] as List).whereType<String>());
    if (participants.length != 2) return 'Chat';

    final otherUserId = participants.firstWhere((id) => id != currentUser!.uid, orElse: () => '');

    if (otherUserId.isEmpty) return 'Chat';

    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(otherUserId).get();
      final userData = userDoc.data();
      if (userData != null) {
        final firstName = userData['firstName'] ?? '';
        final lastName = userData['lastName'] ?? '';
        final fullName = '$firstName $lastName'.trim();
        _privateChatNamesCache[chatId] = fullName.isNotEmpty ? fullName : 'Chat';
        return _privateChatNamesCache[chatId]!;
      }
    } catch (_) {
      // On any error, fallback to 'Chat'
    }

    _privateChatNamesCache[chatId] = 'Chat';
    return 'Chat';
  }

  /// Builds UI tile for each chat in the chat list
  Widget _buildChatTile(DocumentSnapshot doc) {
    final data = (doc.data() ?? {}) as Map<String, dynamic>;

    // Only display chats involving friends (or groups)
    if (!_isChatWithFriend(data)) {
      return const SizedBox.shrink();
    }

    // Extract last message and timestamp
    final lastMsg = (data['lastMessage'] ?? '') as String;
    final time = data['lastMessageTime'] is Timestamp
        ? DateFormat('hh:mm a').format((data['lastMessageTime'] as Timestamp).toDate())
        : '';

    // Get unread message count for current user
    final unread = (data['unreadCount'] is Map)
        ? (data['unreadCount'][currentUser!.uid] ?? 0)
        : 0;

    final chatId = doc.id;

    final isGroup = data['isGroup'] ?? false;

    // For groups, use group name, else show other user's full name (async)
    final titleWidget = isGroup
        ? Text(
            (data['name'] as String? ?? 'Group'),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          )
        : FutureBuilder<String>(
            future: _fetchOtherUserNameForChat(data, chatId),
            builder: (context, snapshot) {
              final displayName = snapshot.connectionState == ConnectionState.done && snapshot.hasData
                  ? snapshot.data!
                  : (data['chatName'] as String? ?? 'Chat');

              return Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              );
            },
          );

    // Detect if other user(s) are typing
    final typingUsers = (data['typing'] is Map) ? data['typing'] : {};
    final isTyping = typingUsers is Map &&
        typingUsers.entries.any((e) => e.key != currentUser!.uid && e.value == true);

    return Dismissible(
      key: Key(chatId),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      onDismissed: (_) async {
        // Delete chat document on swipe to delete
        await FirebaseFirestore.instance.collection('chats').doc(chatId).delete();
      },
      child: GestureDetector(
        // Long press to select chat for batch actions
        onLongPress: () => setState(() => selectedChats.add(chatId)),
        onTap: () async {
          // Mark messages as read by resetting unread count
          await FirebaseFirestore.instance.collection('chats').doc(chatId).update({
            'unreadCount.${currentUser!.uid}': 0,
          });

          if (!mounted) return;

          // Navigate to chat conversation screen
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatScreen(
                chatId: chatId,
                chatName: isGroup
                    ? (data['name'] as String? ?? 'Group')
                    : _privateChatNamesCache[chatId] ?? (data['chatName'] ?? 'Chat'),
                isGroup: isGroup,
              ),
            ),
          );
        },
        child: Container(
          // Highlight selected chats with a different background
          color: selectedChats.contains(chatId)
              ? Colors.grey.shade200
              : Colors.transparent,
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            leading: Stack(
              children: [
                CircleAvatar(
                  backgroundImage: (data['avatarUrl'] != null && (data['avatarUrl'] as String).isNotEmpty)
                      ? NetworkImage(data['avatarUrl'] as String)
                      : null,
                  backgroundColor: Colors.grey.shade200,
                  radius: 24,
                  child: (data['avatarUrl'] == null || (data['avatarUrl'] as String).isEmpty)
                      ? Icon(
                          isGroup ? Icons.groups : Icons.person,
                          color: Colors.grey,
                        )
                      : null,
                ),
                // Online status indicator
                if (data['isOnline'] == true)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            title: titleWidget,
            subtitle: Text(
              isTyping ? "Typing..." : lastMsg,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontStyle: isTyping ? FontStyle.italic : FontStyle.normal,
                color: isTyping ? Colors.green : Colors.black54,
              ),
            ),
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Display formatted last message time
                Text(time,
                    style: const TextStyle(fontSize: 12, color: Colors.black54)),
                const SizedBox(height: 6),
                // Unread messages count badge
                CircleAvatar(
                  radius: 10,
                  backgroundColor:
                      unread > 0 ? Colors.orange : Colors.transparent,
                  child: Text(
                    unread > 0 ? unread.toString() : '',
                    style:
                        const TextStyle(fontSize: 12, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Build the list of chats by listening to chat data stream
  Widget _buildChatList() {
    return StreamBuilder<QuerySnapshot>(
      stream: _allChatsStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];

        // Filter chats to only include those involving friends
        final filteredDocs = docs.where((doc) {
          final data = (doc.data() ?? {}) as Map<String, dynamic>;
          return _isChatWithFriend(data);
        }).toList();

        if (filteredDocs.isEmpty) {
          return const Center(child: Text('No chats found'));
        }

        // Display list of chat tiles
        return ListView.builder(
          itemCount: filteredDocs.length,
          itemBuilder: (context, index) {
            return _buildChatTile(filteredDocs[index]);
          },
        );
      },
    );
  }

  /// Build main UI scaffold for chat tab
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header with title and create group button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Expanded(
                    child: Center(
                      child: Text(
                        'LifeLens Chat',
                        style:
                            TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.group_add),
                    onPressed: _showCreateGroupScreen,
                  ),
                ],
              ),
            ),
            // Expanded list of chats
            Expanded(
              child: _buildChatList(),
            ),
          ],
        ),
      ),
      // Floating action button to start a private chat
      floatingActionButton: FloatingActionButton(
        onPressed: _startPrivateChat,
        child: const Icon(Icons.chat),
      ),
    );
  }
}

/// Screen to create a new group chat by selecting friends and naming the group
class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;

  /// List of friends available for group selection
  List<DocumentSnapshot> friends = [];

  /// Set of friend IDs selected to be added to group
  Set<String> selectedFriends = {};

  /// Controller for the group name input field
  final TextEditingController groupNameController = TextEditingController();

  /// Loading indicator for friends fetching
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetchFriends();
  }

  /// Fetch friends from Firestore excluding the current user
  Future<void> _fetchFriends() async {
    final query = await FirebaseFirestore.instance
        .collection('users')
        .where(FieldPath.documentId, isNotEqualTo: currentUser!.uid)
        .get();

    setState(() {
      friends = query.docs;
      loading = false;
    });
  }

  /// Create the group chat document in Firestore
  Future<void> _createGroup() async {
    final name = groupNameController.text.trim();

    // Validate input: group name and at least one member
    if (name.isEmpty || selectedFriends.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Enter group name and select members')));
      return;
    }

    // Compose participants list including current user
    final participants = [currentUser!.uid, ...selectedFriends.toList()];

    final docRef = FirebaseFirestore.instance.collection('chats').doc();

    // Create group chat document with initial data
    await docRef.set({
      'name': name,
      'isGroup': true,
      'participants': participants,
      'lastMessage': '',
      'lastMessageTime': Timestamp.now(),
      'unreadCount': {},
      'typing': {},
      'avatarUrl': null,
      'isOnline': false,
    });

    if (!mounted) return;

    // Return to previous screen after creation
    Navigator.pop(context);
  }

  /// Build UI for group creation screen
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Group'),
        actions: [
          TextButton(
            onPressed: _createGroup,
            child: const Text('Create', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Input for group name
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: TextField(
                    controller: groupNameController,
                    decoration:
                        const InputDecoration(labelText: 'Group Name'),
                  ),
                ),
                // List of friends to select/deselect
                Expanded(
                  child: ListView.builder(
                    itemCount: friends.length,
                    itemBuilder: (context, index) {
                      final friend = friends[index];
                      final data = friend.data() as Map<String, dynamic>;
                      final isSelected = selectedFriends.contains(friend.id);
                      return ListTile(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              selectedFriends.remove(friend.id);
                            } else {
                              selectedFriends.add(friend.id);
                            }
                          });
                        },
                        leading: CircleAvatar(
                          backgroundImage: (data['avatarUrl'] != null && (data['avatarUrl'] as String).isNotEmpty)
                              ? NetworkImage(data['avatarUrl'] as String)
                              : null,
                          backgroundColor: Colors.grey.shade200,
                          child: (data['avatarUrl'] == null || (data['avatarUrl'] as String).isEmpty)
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(data['name'] ?? 'Unknown'),
                        trailing: isSelected
                            ? const Icon(Icons.check_circle, color: Colors.green)
                            : const Icon(Icons.radio_button_unchecked),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

/// Screen to select a friend and either open existing chat or create a new private chat
class SelectFriendScreen extends StatefulWidget {
  const SelectFriendScreen({super.key});

  @override
  State<SelectFriendScreen> createState() => _SelectFriendScreenState();
}

class _SelectFriendScreenState extends State<SelectFriendScreen> {
  final currentUser = FirebaseAuth.instance.currentUser;

  /// List of friends to choose from
  List<DocumentSnapshot> friends = [];

  /// Loading indicator for fetching friends
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _fetchFriends();
  }

  /// Fetch friends of current user from Firestore (only those in 'friends' list)
  Future<void> _fetchFriends() async {
    if (currentUser == null) return;

    // Get current user's friend IDs list
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
    final userData = userDoc.data();

    List<String> friendsIds = [];
    if (userData != null && userData['friends'] is List) {
      friendsIds = List<String>.from(userData['friends'].whereType<String>());
    }

    if (friendsIds.isEmpty) {
      // No friends
      setState(() {
        friends = [];
        loading = false;
      });
      return;
    }

    // Firestore allows 'whereIn' up to 10 elements, so handle if more friends exist
    List<DocumentSnapshot> allFriends = [];
    const batchSize = 10;
    for (var i = 0; i < friendsIds.length; i += batchSize) {
      final batchIds = friendsIds.sublist(i, i + batchSize > friendsIds.length ? friendsIds.length : i + batchSize);
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: batchIds)
          .get();

      allFriends.addAll(querySnapshot.docs);
    }

    setState(() {
      friends = allFriends;
      loading = false;
    });
  }

  /// Open existing private chat with friend if exists, otherwise create new chat document
  Future<void> _openOrCreateChat(DocumentSnapshot friend) async {
    final friendId = friend.id;

    // Query all non-group chats containing current user
    final chatQuery = await FirebaseFirestore.instance
        .collection('chats')
        .where('isGroup', isEqualTo: false)
        .where('participants', arrayContains: currentUser!.uid)
        .get();

    String? existingChatId;

    // Search for a private chat with exactly these two participants
    for (var chatDoc in chatQuery.docs) {
      final participants = List<String>.from(
          (chatDoc['participants'] as List).whereType<String>());

      // Check both users match: exactly currentUser.uid and friendId
      if (participants.length == 2 &&
          participants.contains(currentUser!.uid) &&
          participants.contains(friendId)) {
        existingChatId = chatDoc.id;
        break;
      }
    }

    if (!mounted) return;

    if (existingChatId != null) {
      // Navigate to existing chat if found
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: existingChatId!,
            chatName: friend['name'] ?? 'Chat',
            isGroup: false,
          ),
        ),
      );
    } else {
      // Create new chat document if none exists
      final docRef = FirebaseFirestore.instance.collection('chats').doc();
      await docRef.set({
        'isGroup': false,
        'participants': [currentUser!.uid, friendId],
        'chatName': friend['name'] ?? 'Chat',
        'lastMessage': '',
        'lastMessageTime': Timestamp.now(),
        'unreadCount': {},
        'typing': {},
        'avatarUrl': friend['avatarUrl'],
        'isOnline': false,
      });

      if (!mounted) return;

      // Navigate to newly created chat
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: docRef.id,
            chatName: friend['name'] ?? 'Chat',
            isGroup: false,
          ),
        ),
      );
    }
  }

  /// Build list of friends with tap to open or create private chat
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Friend'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : friends.isEmpty
              ? const Center(child: Text('No friends found'))
              : ListView.builder(
                  itemCount: friends.length,
                  itemBuilder: (context, index) {
                    final friend = friends[index];
                    final data = friend.data() as Map<String, dynamic>? ?? {};

                    return ListTile(
                      onTap: () => _openOrCreateChat(friend),
                      leading: CircleAvatar(
                        backgroundImage: (data['avatarUrl'] != null &&
                                (data['avatarUrl'] as String).isNotEmpty)
                            ? NetworkImage(data['avatarUrl'] as String)
                            : null,
                        backgroundColor: Colors.grey.shade200,
                        child: (data['avatarUrl'] == null ||
                                (data['avatarUrl'] as String).isEmpty)
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(data['name'] ?? 'Unknown'),
                    );
                  },
                ),
    );
  }
}
