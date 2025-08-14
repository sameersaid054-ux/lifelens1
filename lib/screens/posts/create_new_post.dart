import 'package:flutter/material.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  String _audience = 'Public';
  String _album = 'Add to Album';
  String _limitedAudience = 'Limited Audience';
  String _aiLabel = 'AI Label Off';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create a Post'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 1,
        leading: BackButton(color: Colors.black87),
        actions: [
          TextButton(
            onPressed: () {
              // Implement next action (posting)
            },
            child: const Text('Next'),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User info row
            Row(
              children: const [
                CircleAvatar(radius: 20, backgroundColor: Colors.grey),
                SizedBox(width: 12),
                Text(
                  'Evarist Henry Kilasila',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Dropdowns row 1: Audience and Album
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildDropdown('Public', (val) => setState(() => _audience = val), _audience, Icons.public),
                _buildDropdown('Add to Album', (val) => setState(() => _album = val), _album, Icons.photo_album),
              ],
            ),
            const SizedBox(height: 8),

            // Dropdowns row 2: Limited Audience and AI Label
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildDropdown('Limited Audience', (val) => setState(() => _limitedAudience = val), _limitedAudience, Icons.lock),
                _buildDropdown('AI Label Off', (val) => setState(() => _aiLabel = val), _aiLabel, Icons.add),
              ],
            ),
            const SizedBox(height: 16),

            // Post text area
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xff60c7eb), Color(0xff5de7e7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Center(
                child: Text(
                  'Tap to add text or elements',
                  style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Empty space below (white box)
            Container(
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            // Add bottom padding or expand with more widgets
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, ValueChanged<String> onChanged, String currentValue, IconData icon) {
    return DropdownButton<String>(
      value: currentValue,
      underline: Container(),
      icon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.blue),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_drop_down, color: Colors.grey),
        ],
      ),
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
      items: [
        DropdownMenuItem(value: label, child: Text(label)),
        // Add more options as needed
        DropdownMenuItem(value: 'Option 1', child: Text('Option 1')),
        DropdownMenuItem(value: 'Option 2', child: Text('Option 2')),
      ],
    );
  }
}
