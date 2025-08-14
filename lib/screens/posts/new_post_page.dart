// lib/screens/posts/new_post_page.dart

// ignore_for_file: unnecessary_null_comparison, use_super_parameters

import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';

import 'package:lifelens1/screens/posts/post_editing.dart';

class NewPostPage extends StatelessWidget {
  const NewPostPage({super.key});

  @override
  Widget build(BuildContext context) => const GalleryScreen();
}

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({Key? key}) : super(key: key);

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  List<AssetEntity> _media = [];
  final List<AssetEntity> _selected = [];
  List<AssetPathEntity> _albums = [];
  AssetPathEntity? _currentAlbum;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAlbums();
  }

  Future<void> _loadAlbums() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    if (!ps.isAuth) {
      PhotoManager.openSetting();
      if (mounted) setState(() => _loading = false);
      return;
    }

    _albums = await PhotoManager.getAssetPathList(type: RequestType.common);

    if (_albums.isNotEmpty) {
      _currentAlbum = _albums.first;
      await _loadMedia(_currentAlbum!);
    } else {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMedia(AssetPathEntity album) async {
    setState(() => _loading = true);
    final media = await album.getAssetListPaged(page: 0, size: 500);
    if (mounted) {
      setState(() {
        _media = media;
        _loading = false;
      });
    }
  }

  void _onTapAsset(AssetEntity a) {
    setState(() {
      if (_selected.contains(a)) {
        _selected.remove(a);
      } else {
        _selected.add(a);
      }
    });
  }

  Future<void> _openCamera() async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(source: ImageSource.camera, imageQuality: 85);
    if (xfile == null) return;

    final saved = await PhotoManager.editor.saveImageWithPath(xfile.path);
    if (saved != null) {
      await _loadMedia(_currentAlbum!);
      final justAdded =
          _media.firstWhere((m) => m.id == saved.id, orElse: () => saved);
      if (mounted) setState(() => _selected.insert(0, justAdded));
    }
  }

  void _next() {
    if (_selected.isEmpty) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PostEditorPage(selected: List.of(_selected)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Post'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Settings clicked')),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _openCamera,
          ),
          if (_selected.isNotEmpty)
            TextButton(
              onPressed: _next,
              child: Text('Next (${_selected.length})'),
            ),
        ],
      ),
      body: Stack(
        children: [
          _loading
              ? const Center(child: CircularProgressIndicator())
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8),
                  itemCount: _media.length,
                  itemBuilder: (context, idx) {
                    final a = _media[idx];
                    final isSel = _selected.contains(a);
                    return FutureBuilder<Uint8List?>(
                      future: a.thumbnailDataWithSize(const ThumbnailSize(200, 200)),
                      builder: (context, snap) {
                        Widget content;
                        if (snap.connectionState == ConnectionState.done && snap.hasData) {
                          content = Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(snap.data!, fit: BoxFit.cover),
                              if (isSel)
                                Container(
                                  color: Colors.black45,
                                  child: const Center(
                                      child: Icon(Icons.check_circle,
                                          color: Colors.blueAccent, size: 36)),
                                ),
                            ],
                          );
                        } else {
                          content = Container(color: Colors.grey.shade200);
                        }
                        return GestureDetector(onTap: () => _onTapAsset(a), child: content);
                      },
                    );
                  },
                ),
          // Dropdown button at bottom-right
          if (_albums.isNotEmpty)
            Positioned(
              bottom: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                ),
                child: DropdownButton<AssetPathEntity>(
                  value: _currentAlbum,
                  underline: const SizedBox(),
                  items: _albums
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text(a.name, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (a) {
                    if (a == null) return;
                    setState(() => _currentAlbum = a);
                    _loadMedia(a);
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
