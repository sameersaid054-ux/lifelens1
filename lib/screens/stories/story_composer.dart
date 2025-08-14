// lib/screens/create_story_screen.dart
// ignore_for_file: unused_element, deprecated_member_use, curly_braces_in_flow_control_structures, prefer_final_fields, use_build_context_synchronously, unused_import, unused_field, duplicate_ignore

import 'dart:io';
// ignore: unused_import
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:video_player/video_player.dart';

// Firebase imports
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:path/path.dart' as path;

class CreateStoryScreen extends StatefulWidget {
  const CreateStoryScreen({super.key});

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  final _picker = ImagePicker();
  File? _pickedFile;
  String _mediaType = 'image'; // or 'video' or 'text'
  VideoPlayerController? _videoController;

  // caption controller used when editing inline
  final TextEditingController _captionController = TextEditingController();
  final FocusNode _captionFocus = FocusNode();

  // overlays
  final List<_TextOverlay> _texts = [];
  final List<_StickerOverlay> _stickers = [];

  // audience visibility
  String _visibility = 'friends'; // friends | onlyme | public

  // text style controls
  String _selectedFont = 'Roboto';
  double _textFontSize = 28;
  TextAlign _textAlign = TextAlign.center;
  Color _textColor = Colors.black;
  // **Important**: text background color (selected from right vertical palette)
  Color _textBgColor = Colors.transparent;

  // right-side color palette behavior
  bool _paletteExpanded = false;
  final List<Color> _paletteColors = [
    Colors.red,
    Colors.orange,
    Colors.purple,
    Colors.blue,
    Colors.indigo,
    Colors.teal,
    Colors.green,
    Colors.cyan,
    Colors.lime,
    Colors.white
  ];

  // For editing inline
  bool _isEditingTextInline = false;

  // Uploading state
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _captionController.dispose();
    _captionFocus.dispose();
    super.dispose();
  }

  Future<void> _pickImageFromGallery() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1920);
    if (picked == null) return;
    _clearVideo();
    setState(() {
      _pickedFile = File(picked.path);
      _mediaType = 'image';
    });
  }

  Future<void> _takePhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1920);
    if (picked == null) return;
    _clearVideo();
    setState(() {
      _pickedFile = File(picked.path);
      _mediaType = 'image';
    });
  }

  Future<void> _pickVideoFromGallery() async {
    final picked = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 60));
    if (picked == null) return;
    _setVideo(File(picked.path));
  }

  Future<void> _recordVideo() async {
    final picked = await _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(seconds: 60));
    if (picked == null) return;
    _setVideo(File(picked.path));
  }

  void _setVideo(File file) {
    _pickedFile = file;
    _mediaType = 'video';
    _videoController?.dispose();
    _videoController = VideoPlayerController.file(file)
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _videoController?.setLooping(true);
        _videoController?.play();
      });
    setState(() {});
  }

  void _clearVideo() {
    _videoController?.pause();
    _videoController?.dispose();
    _videoController = null;
  }

  Future<void> _pickMusic() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result == null || result.files.isEmpty) return;
    // Keep this as placeholder — integrate with your upload if needed
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Music attached (mock)')));
  }

  Future<void> _chooseEffect() async {
    final eff = await showModalBottomSheet<String?>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(title: const Text('None'), onTap: () => Navigator.pop(c, 'none')),
          ListTile(title: const Text('Grayscale'), onTap: () => Navigator.pop(c, 'grayscale')),
          ListTile(title: const Text('Sepia'), onTap: () => Navigator.pop(c, 'sepia')),
        ]),
      ),
    );
    if (eff != null) {
      // apply chosen effect — placeholder for future
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Effect: $eff')));
    }
  }

  Future<void> _addSticker() async {
    final overlay = await showDialog<_StickerOverlay>(
      context: context,
      builder: (c) => _AddStickerDialog(),
    );
    if (overlay != null) setState(() => _stickers.add(overlay));
  }

  Future<void> _addTextInline() async {
    if (_pickedFile == null) {
      // show inline editing for text-only story
      setState(() {
        _isEditingTextInline = true;
      });
      Future.delayed(const Duration(milliseconds: 100), () {
        if (mounted) FocusScope.of(context).requestFocus(_captionFocus);
      });
      return;
    }

    // If media present, add a draggable overlay via dialog editing
    final result = await showDialog<_TextOverlay>(
      context: context,
      builder: (c) => _AddTextDialog(),
    );
    if (result != null) setState(() => _texts.add(result));
  }

  // New method to handle inline text editing completion (acting as "Done")
  void _completeInlineEditing() {
    if (_isEditingTextInline) {
      setState(() {
        _isEditingTextInline = false;
        // convert inline text to overlay so user can drag it if desired
        if (_captionController.text.trim().isNotEmpty) {
          final t = _TextOverlay(
            id: const Uuid().v4(),
            text: _captionController.text.trim(),
            x: 0.5,
            y: 0.5,
            fontSize: _textFontSize,
            color: _textColor,
            bgColor: _textBgColor,
          );
          _texts.add(t);
          _captionController.clear();
        }
      });
      FocusScope.of(context).unfocus();
    }
  }

  Future<void> _uploadStory() async {
    // Real upload: image/video -> Firebase Storage; text-only -> Firestore doc without mediaUrl
    // Validate
    if (_pickedFile == null && _captionController.text.trim().isEmpty && _texts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please add text or media')));
      return;
    }

    setState(() => _isUploading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Not signed in')));
        setState(() => _isUploading = false);
        return;
      }

      String? mediaUrl;
      String mediaType = 'text';

      if (_pickedFile != null) {
        // Upload file to Firebase Storage
        final ext = path.extension(_pickedFile!.path).toLowerCase();
        mediaType = ext == '.mp4' || ext == '.mov' || ext == '.mkv' ? 'video' : 'image';
        final fileName = '${user.uid}/${DateTime.now().millisecondsSinceEpoch}_${const Uuid().v4()}$ext';
        final storageRef = FirebaseStorage.instance.ref().child('stories').child(fileName);

        final uploadTask = storageRef.putFile(_pickedFile!);
        // optional: you could listen to uploadTask.snapshotEvents for progress
        final snapshot = await uploadTask.whenComplete(() {});
        if (snapshot.state == TaskState.success) {
          mediaUrl = await storageRef.getDownloadURL();
        } else {
          throw Exception('Upload failed');
        }
      } else {
        mediaType = 'text';
      }

      // Build overlays map
      final overlays = {
        'texts': _texts.map((t) => t.toMap()).toList(),
        'stickers': _stickers.map((s) => s.toMap()).toList(),
        'caption': _captionController.text.trim(),
        'textStyle': {
          'font': _selectedFont,
          'color': '#${_textColor.value.toRadixString(16)}',
          'bg': '#${_textBgColor.value.toRadixString(16)}',
          'align': _textAlign.toString(),
          'fontSize': _textFontSize,
        }
      };

      final createdAt = FieldValue.serverTimestamp();
      final expiresAt = Timestamp.fromDate(DateTime.now().add(const Duration(hours: 24)));

      final doc = {
        'ownerId': user.uid,
        'mediaUrl': mediaUrl,
        'mediaType': mediaType,
        'visibility': _visibility,
        'overlays': overlays,
        'backgroundColor': _textBgColor.value, // store integer value
        'createdAt': createdAt,
        'expiresAt': expiresAt,
        'viewers': [],
      };

      await FirebaseFirestore.instance.collection('stories').add(doc);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Story uploaded successfully!')));

      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _toggleVisibility() {
    setState(() {
      if (_visibility == 'friends') _visibility = 'onlyme';
      else if (_visibility == 'onlyme') _visibility = 'public';
      else _visibility = 'friends';
    });
  }

  // ------------------ Preview building ------------------
  Widget _buildPreview() {
    // When no media, show canvas with background color
    final base = _pickedFile == null
        ? Container(
            color: _textBgColor == Colors.transparent ? Colors.white : _textBgColor,
            width: double.infinity,
            height: double.infinity,
            child: Center(
              child: GestureDetector(
                onTap: () {
                  // focus inline editing
                  setState(() {
                    _isEditingTextInline = true;
                  });
                  Future.delayed(const Duration(milliseconds: 100), () {
                    if (mounted) FocusScope.of(context).requestFocus(_captionFocus);
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _isEditingTextInline
                        ? SizedBox(
                            width: MediaQuery.of(context).size.width * 0.8,
                            child: TextField(
                              focusNode: _captionFocus,
                              controller: _captionController,
                              textAlign: _textAlign,
                              style: TextStyle(fontSize: _textFontSize, color: _textColor, fontFamily: _selectedFont, backgroundColor: _textBgColor),
                              maxLines: 10,
                              decoration: const InputDecoration(border: InputBorder.none, hintText: 'Write something...'),
                            ),
                          )
                        : Text(
                            _captionController.text.isEmpty ? 'Tap "Aa" to add text' : _captionController.text,
                            textAlign: _textAlign,
                            style: TextStyle(
                              fontSize: _captionController.text.isEmpty ? 18 : _textFontSize,
                              fontFamily: _selectedFont,
                              color: _textColor.withOpacity(0.9),
                              backgroundColor: _textBgColor,
                            ),
                          ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
          )
        : ClipRect(
            child: Container(
              color: _textBgColor == Colors.transparent ? Colors.black : _textBgColor,
              width: double.infinity,
              height: double.infinity,
              child: _mediaType == 'image'
                  ? Image.file(_pickedFile!, fit: BoxFit.cover, width: double.infinity, height: double.infinity)
                  : (_videoController != null && _videoController!.value.isInitialized)
                      ? FittedBox(
                          alignment: Alignment.center,
                          fit: BoxFit.cover,
                          child: SizedBox(
                              width: _videoController!.value.size.width,
                              height: _videoController!.value.size.height,
                              child: VideoPlayer(_videoController!)),
                        )
                      : Container(color: Colors.black),
            ),
          );

    // Overlay stack: base media + overlays
    return GestureDetector(
      onTap: () {
        // This handles the "click outside" to act as "Done"
        if (_isEditingTextInline) {
          _completeInlineEditing();
        }
      },
      child: Stack(
        children: [
          Positioned.fill(child: base),
          // existing text overlays (draggable)
          ..._texts.map((t) => _OverlayTextWidget(
                overlay: t,
                onUpdate: _onTextOverlayUpdated,
                onRemove: _onTextOverlayRemoved,
              )),
          // sticker overlays
          ..._stickers.map((s) => _OverlayStickerWidget(
                overlay: s,
                onUpdate: _onStickerOverlayUpdated,
                onRemove: _onStickerOverlayRemoved,
              )),
          // if inline editing active on blank canvas, show floating controls
          if (_isEditingTextInline) _buildInlineTextControls(),
          // Optional uploading indicator
          if (_isUploading)
            const Positioned.fill(
              child: ColoredBox(
                color: Colors.black45,
              ),
            ),
          if (_isUploading)
            const Center(
              child: CircularProgressIndicator(),
            ),
        ],
      ),
    );
  }

  // inline text controls appear near bottom when editing inline (font, color, done)
  Widget _buildInlineTextControls() {
    return Positioned(
      left: 12,
      right: 12,
      bottom: 140,
      child: Material(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: [
              DropdownButton<String>(
                value: _selectedFont,
                dropdownColor: Colors.white,
                onChanged: (v) => setState(() => _selectedFont = v ?? _selectedFont),
                items: ['Roboto', 'Georgia', 'Pacifico', 'Montserrat'].map((f) => DropdownMenuItem(value: f, child: Text(f))).toList(),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => setState(() => _textAlign = TextAlign.left),
                icon: Icon(Icons.format_align_left, color: _textAlign == TextAlign.left ? Colors.white : Colors.white54),
              ),
              IconButton(
                onPressed: () => setState(() => _textAlign = TextAlign.center),
                icon: Icon(Icons.format_align_center, color: _textAlign == TextAlign.center ? Colors.white : Colors.white54),
              ),
              IconButton(
                onPressed: () => setState(() => _textAlign = TextAlign.right),
                icon: Icon(Icons.format_align_right, color: _textAlign == TextAlign.right ? Colors.white : Colors.white54),
              ),
              const SizedBox(width: 8),
              // color for text itself
              GestureDetector(
                onTap: () async {
                  // This toggles the right palette (already implemented) — keep behavior
                  setState(() => _paletteExpanded = !_paletteExpanded);
                },
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: _textColor, shape: BoxShape.circle, border: Border.all(color: Colors.white70)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // overlay update handlers
  void _onTextOverlayUpdated(_TextOverlay updated) {
    final idx = _texts.indexWhere((e) => e.id == updated.id);
    if (idx >= 0) setState(() => _texts[idx] = updated);
  }

  void _onTextOverlayRemoved(String id) {
    setState(() => _texts.removeWhere((t) => t.id == id));
  }

  void _onStickerOverlayUpdated(_StickerOverlay updated) {
    final idx = _stickers.indexWhere((e) => e.id == updated.id);
    if (idx >= 0) setState(() => _stickers[idx] = updated);
  }

  void _onStickerOverlayRemoved(String id) {
    setState(() => _stickers.removeWhere((s) => s.id == id));
  }

  // ----------------- Build -----------------
  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Top bar = avatar + Your Story + visibility + close
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.transparent,
              child: Row(
                children: [
                  CircleAvatar(radius: 18, backgroundColor: Colors.grey[300], child: const Icon(Icons.person, color: Colors.black54)),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Your Story', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  GestureDetector(
                    onTap: _toggleVisibility,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(0.08), borderRadius: BorderRadius.circular(24)),
                      child: Row(
                        children: [
                          const Icon(Icons.lock_outline, size: 16, color: Colors.white70),
                          const SizedBox(width: 6),
                          Text(
                            _visibility == 'friends' ? 'Friends' : (_visibility == 'onlyme' ? 'Only me' : 'Public'),
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),

            // main preview area
            Expanded(
              child: Stack(
                children: [
                  _buildPreview(),

                  // Top right: settings + color palette vertically
                  Positioned(
                    top: 12 + topPadding,
                    right: 12,
                    child: Column(
                      children: [
                        // Settings icon
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.settings, size: 20, color: Colors.black),
                            onPressed: () {},
                          ),
                        ),
                        const SizedBox(height: 10),
                        // Color palette toggle and palette
                        Column(
                          children: [
                            GestureDetector(
                              onTap: () => setState(() => _paletteExpanded = !_paletteExpanded),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: const Icon(Icons.color_lens, color: Colors.black),
                              ),
                            ),
                            AnimatedSize(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeInOut,
                              child: _paletteExpanded
                                  ? Column(
                                      children: _paletteColors
                                          .map((c) => GestureDetector(
                                                onTap: () => setState(() {
                                                  _textBgColor = c.withOpacity(0.95);
                                                  _paletteExpanded = false; // Automatically close after picking
                                                }),
                                                child: Container(
                                                  margin: const EdgeInsets.symmetric(vertical: 6),
                                                  width: 34,
                                                  height: 34,
                                                  decoration: BoxDecoration(
                                                    color: c,
                                                    shape: BoxShape.circle,
                                                    boxShadow: const [
                                                      BoxShadow(
                                                        color: Colors.black26,
                                                        blurRadius: 4,
                                                        offset: Offset(0, 2),
                                                      )
                                                    ],
                                                  ),
                                                ),
                                              ))
                                          .toList(),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // bottom action bar
            Container(
              color: Colors.black87,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // icon row
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _bottomTile(icon: Icons.text_fields, label: 'Aa', onTap: _addTextInline),
                        _bottomTile(icon: Icons.emoji_emotions, label: 'Stickers', onTap: _addSticker),
                        _bottomTile(icon: Icons.music_note, label: 'Music', onTap: _pickMusic),
                        _bottomTile(icon: Icons.auto_awesome, label: 'Effects', onTap: _chooseEffect),
                        _bottomTile(icon: Icons.photo_library, label: 'Gallery', onTap: _pickImageFromGallery),
                        _bottomTile(icon: Icons.camera_alt, label: 'Camera', onTap: _takePhoto),
                        _bottomTile(icon: Icons.videocam, label: 'Record', onTap: _recordVideo),
                        _bottomTile(icon: Icons.video_library, label: 'Video', onTap: _pickVideoFromGallery),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const SizedBox(width: 8),
                      // Share button styled similar to image
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _isUploading ? null : _uploadStory,
                          icon: const Icon(Icons.share),
                          label: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(_isUploading ? 'Uploading...' : 'Share Story', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF2D7BFF),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Privacy text + small lock icon (redundant but matches image)
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomTile({required IconData icon, required String label, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
        ],
      ),
    );
  }
}

/// ---------------- Overlay models & widgets ----------------

class _TextOverlay {
  final String id;
  String text;
  double x; // 0..1 normalized from left
  double y; // 0..1 normalized from top
  double scale;
  double rotation;
  Color color;
  double fontSize;
  Color bgColor;

  _TextOverlay({
    required this.id,
    required this.text,
    required this.x,
    required this.y,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.color = Colors.white,
    this.fontSize = 20,
    this.bgColor = Colors.transparent,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'text': text,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'color': '#${color.value.toRadixString(16)}',
        'bg': '#${bgColor.value.toRadixString(16)}',
        'fontSize': fontSize,
      };

  static _TextOverlay fromMap(Map<String, dynamic> m) {
    Color parseColor(String? s, Color fallback) {
      if (s == null) return fallback;
      final cleaned = s.replaceFirst('#', '');
      try {
        return Color(int.parse(cleaned, radix: 16));
      } catch (_) {
        return fallback;
      }
    }

    return _TextOverlay(
      id: m['id'] ?? const Uuid().v4(),
      text: m['text'] ?? '',
      x: (m['x'] ?? 0.5).toDouble(),
      y: (m['y'] ?? 0.5).toDouble(),
      scale: (m['scale'] ?? 1.0).toDouble(),
      rotation: (m['rotation'] ?? 0.0).toDouble(),
      color: parseColor(m['color'], Colors.white),
      bgColor: parseColor(m['bg'], Colors.transparent),
      fontSize: (m['fontSize'] ?? 20).toDouble(),
    );
  }
}

class _OverlayTextWidget extends StatefulWidget {
  final _TextOverlay overlay;
  final void Function(_TextOverlay) onUpdate;
  final void Function(String) onRemove;

  const _OverlayTextWidget({required this.overlay, required this.onUpdate, required this.onRemove});

  @override
  State<_OverlayTextWidget> createState() => _OverlayTextWidgetState();
}

class _OverlayTextWidgetState extends State<_OverlayTextWidget> {
  late _TextOverlay _o;
  // ignore: unused_field
  Offset _positionOffset = Offset.zero; // pixel offset used for movement
  double _startScale = 1.0;
  double _startRotation = 0.0;

  @override
  void initState() {
    super.initState();
    _o = widget.overlay;
  }

  // To simplify, we place overlays using FractionalTranslation relative to parent size.
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, constraints) {
      final px = (_o.x * constraints.maxWidth).clamp(0.0, constraints.maxWidth);
      final py = (_o.y * constraints.maxHeight).clamp(0.0, constraints.maxHeight);

      return Positioned(
        left: px - 60 * _o.scale,
        top: py - 20 * _o.scale,
        child: GestureDetector(
          onLongPress: () async {
            final action = await showModalBottomSheet<String?>(
              context: context,
              builder: (ctx) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(title: const Text('Edit Text'), onTap: () => Navigator.pop(ctx, 'edit')),
                  ListTile(title: const Text('Delete'), onTap: () => Navigator.pop(ctx, 'delete')),
                  ListTile(title: const Text('Cancel'), onTap: () => Navigator.pop(ctx, null)),
                ]),
              ),
            );
            if (action == 'delete') widget.onRemove(_o.id);
            if (action == 'edit') {
              final updated = await showDialog<_TextOverlay>(
                context: context,
                builder: (ctx) => _AddTextDialog(existing: _o),
              );
              if (updated != null) {
                setState(() => _o = updated);
                widget.onUpdate(_o);
              }
            }
          },
          onScaleStart: (details) {
            _startScale = _o.scale;
            _startRotation = 0.0;
          },
          onScaleUpdate: (details) {
            // move by focalPointDelta: map to new normalized coords
            final newLeft = px + details.focalPointDelta.dx;
            final newTop = py + details.focalPointDelta.dy;
            final nx = (newLeft / constraints.maxWidth).clamp(0.0, 1.0);
            final ny = (newTop / constraints.maxHeight).clamp(0.0, 1.0);
            setState(() {
              _o.x = nx;
              _o.y = ny;
              _o.scale = (_startScale * details.scale).clamp(0.5, 4.0);
            });
            widget.onUpdate(_o);
          },
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateZ(_o.rotation),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(color: _o.bgColor, borderRadius: BorderRadius.circular(6)),
              child: Text(
                _o.text,
                style: TextStyle(fontSize: _o.fontSize * _o.scale, color: _o.color),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _StickerOverlay {
  final String id;
  final String sticker;
  double x;
  double y;
  double scale = 1.0;
  double rotation = 0.0;

  _StickerOverlay({
    required this.id,
    required this.sticker,
    required this.x,
    required this.y,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'sticker': sticker,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
      };
}

class _OverlayStickerWidget extends StatefulWidget {
  final _StickerOverlay overlay;
  final void Function(_StickerOverlay) onUpdate;
  final void Function(String) onRemove;

  const _OverlayStickerWidget({required this.overlay, required this.onUpdate, required this.onRemove});

  @override
  State<_OverlayStickerWidget> createState() => _OverlayStickerWidgetState();
}

class _OverlayStickerWidgetState extends State<_OverlayStickerWidget> {
  late _StickerOverlay _o;
  double _startScale = 1.0;
  double _startRotation = 0.0;

  @override
  void initState() {
    super.initState();
    _o = widget.overlay;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (c, constraints) {
      final px = (_o.x * constraints.maxWidth).clamp(0.0, constraints.maxWidth);
      final py = (_o.y * constraints.maxHeight).clamp(0.0, constraints.maxHeight);

      return Positioned(
        left: px - 24 * _o.scale,
        top: py - 24 * _o.scale,
        child: GestureDetector(
          onLongPress: () async {
            final action = await showModalBottomSheet<String?>(
              context: context,
              builder: (ctx) => SafeArea(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ListTile(title: const Text('Delete Sticker'), onTap: () => Navigator.pop(ctx, 'delete')),
                  ListTile(title: const Text('Cancel'), onTap: () => Navigator.pop(ctx, null)),
                ]),
              ),
            );
            if (action == 'delete') widget.onRemove(_o.id);
          },
          onScaleStart: (details) {
            _startScale = _o.scale;
            _startRotation = 0.0;
          },
          onScaleUpdate: (details) {
            final newLeft = px + details.focalPointDelta.dx;
            final newTop = py + details.focalPointDelta.dy;
            final nx = (newLeft / constraints.maxWidth).clamp(0.0, 1.0);
            final ny = (newTop / constraints.maxHeight).clamp(0.0, 1.0);
            setState(() {
              _o.x = nx;
              _o.y = ny;
              _o.scale = (_startScale * details.scale).clamp(0.5, 4.0);
            });
            widget.onUpdate(_o);
          },
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()..rotateZ(_o.rotation)..scale(_o.scale),
            child: Text(_o.sticker, style: TextStyle(fontSize: 32 * _o.scale)),
          ),
        ),
      );
    });
  }
}

/// ---------------- Dialogs ----------------

class _AddTextDialog extends StatefulWidget {
  final _TextOverlay? existing;
  const _AddTextDialog({this.existing});

  @override
  State<_AddTextDialog> createState() => _AddTextDialogState();
}

class _AddTextDialogState extends State<_AddTextDialog> {
  late TextEditingController _ctrl;
  Color _color = Colors.white;
  Color _bg = Colors.transparent;
  double _fontSize = 20;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.existing?.text ?? '');
    _color = widget.existing?.color ?? Colors.white;
    _bg = widget.existing?.bgColor ?? Colors.transparent;
    _fontSize = widget.existing?.fontSize ?? 20;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'Add Text' : 'Edit Text'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: _ctrl, decoration: const InputDecoration(hintText: 'Type something...')),
          const SizedBox(height: 12),
          Row(children: [
            const Text('Size'),
            Expanded(
              child: Slider(min: 12, max: 72, value: _fontSize, onChanged: (v) => setState(() => _fontSize = v)),
            ),
          ]),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Color'),
              const SizedBox(width: 8),
              _colorButton(Colors.white),
              _colorButton(Colors.black),
              _colorButton(Colors.red),
              _colorButton(Colors.yellow),
              _colorButton(Colors.blue),
              _colorButton(Colors.green),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Background'),
              const SizedBox(width: 8),
              _bgButton(Colors.transparent),
              _bgButton(Colors.white),
              _bgButton(Colors.black),
              _bgButton(Colors.pink),
              _bgButton(Colors.blue),
              _bgButton(Colors.purple),
              _bgButton(Colors.white12),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
            onPressed: () {
              final id = widget.existing?.id ?? const Uuid().v4();
              final overlay = _TextOverlay(
                id: id,
                text: _ctrl.text.trim(),
                x: widget.existing?.x ?? 0.5,
                y: widget.existing?.y ?? 0.5,
                color: _color,
                fontSize: _fontSize,
                bgColor: _bg,
              );
              Navigator.pop(context, overlay);
            },
            child: const Text('Add')),
      ],
    );
  }

  Widget _colorButton(Color c) {
    final selected = c.value == _color.value;
    return GestureDetector(
      onTap: () => setState(() => _color = c),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        width: selected ? 34 : 28,
        height: selected ? 34 : 28,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.black12)),
      ),
    );
  }

  Widget _bgButton(Color c) {
    final selected = c.value == _bg.value;
    return GestureDetector(
      onTap: () => setState(() => _bg = c),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        width: selected ? 34 : 28,
        height: selected ? 34 : 28,
        decoration: BoxDecoration(color: c == Colors.transparent ? Colors.grey[200] : c, shape: BoxShape.circle, border: Border.all(color: Colors.black12)),
        child: c == Colors.transparent ? const Center(child: Icon(Icons.clear, size: 18)) : null,
      ),
    );
  }
}

class _AddStickerDialog extends StatefulWidget {
  const _AddStickerDialog();

  @override
  State<_AddStickerDialog> createState() => _AddStickerDialogState();
}

class _AddStickerDialogState extends State<_AddStickerDialog> {
  final stickers = ['🔥', '❤️', '✨', '😂', '🎉', '👍', '🤩', '🌟', '💯', '😎'];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Pick a Sticker'),
      content: SizedBox(
        width: double.maxFinite,
        child: GridView.builder(
          shrinkWrap: true,
          itemCount: stickers.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 8, crossAxisSpacing: 8),
          itemBuilder: (context, i) {
            final s = stickers[i];
            return GestureDetector(
              onTap: () {
                final overlay = _StickerOverlay(id: const Uuid().v4(), sticker: s, x: 0.5, y: 0.5);
                Navigator.pop(context, overlay);
              },
              child: Center(child: Text(s, style: const TextStyle(fontSize: 30))),
            );
          },
        ),
      ),
    );
  }
}
