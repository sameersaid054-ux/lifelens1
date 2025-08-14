import 'package:flutter/material.dart';

class MoodSelector extends StatelessWidget {
  final String selectedMood;
  final void Function(String) onMoodSelected;

  const MoodSelector({super.key, required this.selectedMood, required this.onMoodSelected});

  @override
  Widget build(BuildContext context) {
    final moods = ["Happy Aura", "Love Bloom", "Vibrant", "Calm", "Energetic"];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: moods.map((mood) {
          final selected = mood == selectedMood;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: ChoiceChip(
              label: Text(mood),
              selected: selected,
              onSelected: (_) => onMoodSelected(mood),
              selectedColor: Colors.orange,
              backgroundColor: Colors.white24,
              labelStyle: TextStyle(color: selected ? Colors.white : Colors.grey),
            ),
          );
        }).toList(),
      ),
    );
  }
}
