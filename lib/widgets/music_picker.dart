import 'package:flutter/material.dart';

class MusicPicker extends StatelessWidget {
  const MusicPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final musicList = [
      'Feeling Good - Nils Smooth',
      'Ocean Breeze - Relaxing Melodies',
      'Urban Dreams - City Pop',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      height: 200,
      child: Column(
        children: [
          const Text('Select Background Music', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: musicList.length,
              itemBuilder: (_, index) => ListTile(
                title: Text(musicList[index]),
                onTap: () => Navigator.pop(context, musicList[index]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
