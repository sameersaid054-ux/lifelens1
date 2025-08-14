import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:just_audio/just_audio.dart';

class OnlineMusicPicker extends StatefulWidget {
  const OnlineMusicPicker({super.key});

  @override
  State<OnlineMusicPicker> createState() => _OnlineMusicPickerState();
}

class _OnlineMusicPickerState extends State<OnlineMusicPicker> {
  List<dynamic> tracks = [];
  final player = AudioPlayer();
  String? currentlyPlaying;

  @override
  void initState() {
    super.initState();
    fetchMusic();
  }

  Future<void> fetchMusic() async {
    final url = Uri.parse('https://api.audius.co/v1/tracks/trending?limit=20');
    final res = await http.get(url);
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      setState(() => tracks = data['data']);
    }
  }

  void playPreview(String url, String id) async {
    if (currentlyPlaying == id) {
      await player.stop();
      setState(() => currentlyPlaying = null);
    } else {
      await player.setUrl(url);
      await player.play();
      setState(() => currentlyPlaying = id);
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 400,
      padding: const EdgeInsets.all(12),
      child: tracks.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              itemCount: tracks.length,
              itemBuilder: (context, index) {
                final track = tracks[index];
                final title = track['title'];
                final artist = track['user']['name'];
                final img = track['artwork']['150x150'];
                final streamUrl = '${track['stream_url']}?app_name=LifeLens';

                return ListTile(
                  leading: CircleAvatar(
                    backgroundImage: NetworkImage(img),
                  ),
                  title: Text(title),
                  subtitle: Text(artist),
                  trailing: IconButton(
                    icon: Icon(
                      currentlyPlaying == track['id'].toString()
                          ? Icons.stop
                          : Icons.play_arrow,
                    ),
                    onPressed: () =>
                        playPreview(streamUrl, track['id'].toString()),
                  ),
                  onTap: () {
                    Navigator.pop(context, {
                      'title': title,
                      'artist': artist,
                      'image': img,
                      'url': streamUrl,
                    });
                  },
                );
              },
            ),
    );
  }
}
