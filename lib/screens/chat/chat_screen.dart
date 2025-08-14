import 'dart:io';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String chatName;
  final bool isGroup;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.chatName,
    required this.isGroup,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser;
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  bool isTyping = false;
  bool isRecording = false;
  String? audioFilePath;

  List<DocumentSnapshot> cachedMessages = [];

  @override
  void initState() {
    super.initState();
    _messageController.addListener(_handleTyping);
  }

  void _handleTyping() {
    final typing = _messageController.text.isNotEmpty;
    if (typing != isTyping) {
      isTyping = typing;
      FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
        'typing': {currentUser!.uid: typing}
      });
    }
  }

  @override
  void dispose() {
    FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
      'typing': {currentUser!.uid: false}
    });
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> _getSenderInfo(String senderId) async {
    final doc = await FirebaseFirestore.instance.collection('users').doc(senderId).get();
    return doc.data() ?? {};
  }

  Future<void> _markMessageRead(DocumentSnapshot msg) async {
    final data = msg.data() as Map<String, dynamic>;
    if (data['senderId'] != currentUser!.uid && !(data['isRead'] ?? false)) {
      await msg.reference.update({'isRead': true});
    }
  }

  Future<void> _sendMessage({String? text, String? attachmentUrl, String? attachmentType}) async {
    if ((text == null || text.trim().isEmpty) && attachmentUrl == null) return;

    final msgRef = FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .doc();

    Map<String, dynamic> messageData = {
      'senderId': currentUser!.uid,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
    };

    if (text != null && text.trim().isNotEmpty) {
      messageData['text'] = text.trim();
    }
    if (attachmentUrl != null && attachmentType != null) {
      messageData['attachmentUrl'] = attachmentUrl;
      messageData['attachmentType'] = attachmentType; // e.g. 'image', 'audio', 'file'
    }

    await msgRef.set(messageData);

    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).update({
      'lastMessage': text ?? (attachmentType != null ? 'Attachment' : ''),
      'lastMessageTime': FieldValue.serverTimestamp(),
      'unreadCount': FieldValue.increment(1),
    });

    _messageController.clear();
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent + 80,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      final url = await _uploadFile(File(pickedFile.path), 'images/${widget.chatId}/${DateTime.now().millisecondsSinceEpoch}.jpg');
      await _sendMessage(attachmentUrl: url, attachmentType: 'image');
    }
  }


  Future<String> _uploadFile(File file, String path) async {
    final ref = FirebaseStorage.instance.ref().child(path);
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Widget _buildAttachmentPreview(String url, String type) {
    switch (type) {
      case 'image':
        return Image.network(url, width: 150, height: 150, fit: BoxFit.cover);
      case 'audio':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.audiotrack, size: 24, color: Colors.grey),
            const SizedBox(width: 8),
            Flexible(child: Text('Audio message')),
          ],
        );
      case 'file':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.insert_drive_file, size: 24, color: Colors.grey),
            const SizedBox(width: 8),
            Flexible(child: Text('File attachment')),
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildMessage(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final isMe = data['senderId'] == currentUser!.uid;
    final time = data['timestamp'] != null
        ? DateFormat('hh:mm a').format((data['timestamp'] as Timestamp).toDate())
        : '';
    final isRead = data['isRead'] ?? false;

    _markMessageRead(doc);

    return FutureBuilder<Map<String, dynamic>>(
      future: _getSenderInfo(data['senderId']),
      builder: (context, snapshot) {
        final senderName = snapshot.data?['name'] ?? 'Unknown';
        final avatarUrl = snapshot.data?['avatarUrl'];

        return Container(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (!isMe)
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundImage:
                          avatarUrl != null ? NetworkImage(avatarUrl) : null,
                      backgroundColor: const Color.fromARGB(255, 200, 200, 200),
                      child: avatarUrl == null
                          ? const Icon(Icons.person, size: 14, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      senderName,
                      style: const TextStyle(fontSize: 12, color: Colors.black87),
                    ),
                  ],
                ),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                constraints: const BoxConstraints(maxWidth: 260),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFD1F3C4) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.05),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: data.containsKey('attachmentUrl')
                    ? _buildAttachmentPreview(
                        data['attachmentUrl'],
                        data['attachmentType'] ?? 'file',
                      )
                    : Text(
                        data['text'] ?? '',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    time,
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  if (isMe)
                    Icon(
                      isRead ? Icons.done_all : Icons.check,
                      color: isRead ? Colors.blue : Colors.grey,
                      size: 16,
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMessages() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .collection('messages')
          .orderBy('timestamp')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          cachedMessages = snapshot.data!.docs;
        }

        return ListView.builder(
          controller: _scrollController,
          itemCount: cachedMessages.length,
          itemBuilder: (context, index) => _buildMessage(cachedMessages[index]),
        );
      },
    );
  }

  Widget _buildTypingIndicator() {
    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('chats').doc(widget.chatId).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final typingMap = data['typing'] ?? {};
        final otherTyping = typingMap.entries
            .where((e) => e.key != currentUser!.uid && e.value == true);
        if (otherTyping.isEmpty) return const SizedBox.shrink();
        return const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Typing...', style: TextStyle(color: Colors.grey)),
          ),
        );
      },
    );
  }

  Future<Widget> _buildGroupSubtitle() async {
    if (!widget.isGroup) return const SizedBox();
    final doc = await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).get();
    final participants = List<String>.from(doc['participants'] ?? []);
    final users = await Future.wait(participants.map((uid) async {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      return userDoc.data()?['name'] ?? 'Unknown';
    }));
    return Text(users.join(', '), style: const TextStyle(fontSize: 11, color: Colors.black54));
  }

  void _startCall({required bool video}) {
    // Placeholder for call signaling logic
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${video ? "Video" : "Audio"} call feature coming soon!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFEFEF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.grey,
              child: Icon(Icons.person, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.chatName, style: const TextStyle(color: Colors.black)),
                  if (widget.isGroup)
                    FutureBuilder<Widget>(
                      future: _buildGroupSubtitle(),
                      builder: (_, snapshot) => snapshot.data ?? const SizedBox(),
                    )
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.call, color: Colors.green),
              onPressed: () => _startCall(video: false)),
          IconButton(
              icon: const Icon(Icons.videocam, color: Colors.green),
              onPressed: () => _startCall(video: true)),
          IconButton(icon: const Icon(Icons.more_vert, color: Colors.black), onPressed: () {}),
        ],
        elevation: 0.5,
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildTypingIndicator(),
          const Divider(height: 1),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              children: [
                IconButton(
                    icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.grey),
                    onPressed: () {
                      // Show emoji picker
                    }),
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(
                      hintText: 'Type a message...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                    icon: const Icon(Icons.attach_file, color: Colors.grey),
                    onPressed: () async {
                      await _pickImage();
                    }),
                IconButton(
                    icon: const Icon(Icons.send, color: Colors.green),
                    onPressed: () {
                      _sendMessage(text: _messageController.text);
                    }),
                // Placeholder mic button - can be expanded to record audio
                IconButton(
                    icon: const Icon(Icons.mic, color: Colors.grey),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Audio recording coming soon!')));
                    }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
