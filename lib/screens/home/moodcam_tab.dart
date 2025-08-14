import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path/path.dart' as path;
import '../../widgets/mood_selector.dart';
import '../../widgets/online_music_picker.dart';

class MoodCamTab extends StatefulWidget {
  const MoodCamTab({super.key});

  @override
  State<MoodCamTab> createState() => _MoodCamTabState();
}

class _MoodCamTabState extends State<MoodCamTab> {
  late CameraController _cameraController;
  late List<CameraDescription> _cameras;
  bool _isCameraInitialized = false;
  bool _isGallery = false;

  String _selectedMood = "Happy Aura";

  // Music fields
  String? _selectedMusicTitle;
  String? _selectedMusicArtist;
  String? _selectedMusicUrl;

  final picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    _cameras = await availableCameras();
    _cameraController =
        CameraController(_cameras.first, ResolutionPreset.high);
    await _cameraController.initialize();
    if (!mounted) return;
    setState(() => _isCameraInitialized = true);
  }

  Future<void> _captureImage() async {
    if (!_cameraController.value.isInitialized) return;

    final image = await _cameraController.takePicture();
    await _uploadToFirebase(File(image.path));
  }

  Future<void> _pickImageFromGallery() async {
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      await _uploadToFirebase(File(picked.path));
    }
  }

  Future<void> _uploadToFirebase(File imageFile) async {
    try {
      final fileName = path.basename(imageFile.path);
      final storageRef =
          FirebaseStorage.instance.ref().child('mood_images/$fileName');
      final uploadTask = await storageRef.putFile(imageFile);
      final imageUrl = await uploadTask.ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('mood_gallery').add({
        'imageUrl': imageUrl,
        'mood': _selectedMood,
        'musicTitle': _selectedMusicTitle ?? '',
        'musicArtist': _selectedMusicArtist ?? '',
        'musicUrl': _selectedMusicUrl ?? '',
        'timestamp': Timestamp.now(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Saved to gallery")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Upload failed: $e")),
      );
    }
  }

  @override
  void dispose() {
    _cameraController.dispose();
    super.dispose();
  }

  Widget _buildCameraView() {
    return Stack(
      children: [
        if (_isCameraInitialized && !_isGallery)
          CameraPreview(_cameraController),
        Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: 40),
            child: ToggleButtons(
              borderColor: Colors.transparent,
              selectedBorderColor: Colors.transparent,
              fillColor: Colors.transparent,
              selectedColor: Colors.orange,
              color: Colors.white,
              isSelected: [_isGallery == false, _isGallery == true],
              onPressed: (index) {
                setState(() => _isGallery = index == 1);
              },
              children: const [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text("Camera"),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text("Gallery"),
                ),
              ],
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MoodSelector(
                  selectedMood: _selectedMood,
                  onMoodSelected: (mood) =>
                      setState(() => _selectedMood = mood),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!_isGallery)
                      GestureDetector(
                        onTap: _captureImage,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.camera_alt,
                              size: 30, color: Colors.white),
                        ),
                      ),
                    if (_isGallery)
                      GestureDetector(
                        onTap: _pickImageFromGallery,
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: Colors.orange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.upload,
                              size: 30, color: Colors.white),
                        ),
                      ),
                    const SizedBox(width: 20),
                    IconButton(
                      icon: const Icon(Icons.music_note, color: Colors.white),
                      onPressed: () async {
                        final music = await showModalBottomSheet<Map>(
                          context: context,
                          builder: (_) => const OnlineMusicPicker(),
                        );
                        if (!mounted) return;
                        if (music != null) {
                          setState(() {
                            _selectedMusicTitle = music['title'];
                            _selectedMusicArtist = music['artist'];
                            _selectedMusicUrl = music['url'];
                          });
                        }
                      },
                    ),
                  ],
                ),
                if (_selectedMusicTitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '🎵 $_selectedMusicTitle by $_selectedMusicArtist',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 12),
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isCameraInitialized || _isGallery
          ? _buildCameraView()
          : const Center(child: CircularProgressIndicator()),
    );
  }
}
