import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PrivacySafetyScreen extends StatefulWidget {
  const PrivacySafetyScreen({super.key});

  @override
  State<PrivacySafetyScreen> createState() => _PrivacySafetyScreenState();
}

class _PrivacySafetyScreenState extends State<PrivacySafetyScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool ghostMode = false;
  bool customViewPermissions = false;
  bool aiModerationAlerts = false;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        final data = doc.data();
        if (data != null) {
          final privacy = data['privacySettings'] ?? {};
          setState(() {
            ghostMode = privacy['ghostMode'] ?? false;
            customViewPermissions = privacy['customViewPermissions'] ?? false;
            aiModerationAlerts = privacy['aiModerationAlerts'] ?? false;
          });
        }
      }
    }
  }

  Future<void> updateSetting(String key, bool value) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).set({
        'privacySettings': {
          key: value,
        }
      }, SetOptions(merge: true));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Privacy & Safety"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0.5,
      ),
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsCard.toggle(
            icon: Icons.lock_outline,
            title: "Ghost Mode",
            subtitle: "Hide your online status and activity from others.",
            value: ghostMode,
            onChanged: (val) {
              setState(() => ghostMode = val);
              updateSetting('ghostMode', val);
            },
          ),
          _SettingsCard.toggle(
            icon: Icons.visibility_outlined,
            title: "Custom View Permissions",
            subtitle: "Control who can see your posts, stories, and profile details.",
            value: customViewPermissions,
            onChanged: (val) {
              setState(() => customViewPermissions = val);
              updateSetting('customViewPermissions', val);
            },
          ),
          _SettingsCard.toggle(
            icon: Icons.warning_amber_outlined,
            title: "AI Moderation Alerts",
            subtitle: "Receive warnings for sensitive content before posting.",
            value: aiModerationAlerts,
            onChanged: (val) {
              setState(() => aiModerationAlerts = val);
              updateSetting('aiModerationAlerts', val);
            },
          ),
          _SettingsCard.action(
            icon: Icons.dashboard_outlined,
            title: "Privacy Dashboard",
            subtitle: "View and manage all your privacy settings and data access.",
            buttonText: "Manage",
            buttonColor: Colors.deepOrange,
            onPressed: () {
              // Navigate to Privacy Dashboard Screen
            },
          ),
          _SettingsCard.action(
            icon: Icons.delete_outline,
            title: "Delete Account",
            subtitle: "Permanently delete your LifeLens account and all data.",
            buttonText: "Delete",
            buttonColor: Colors.red,
            onPressed: () {
              // Confirm & delete user account logic
              
            },
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;

  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  factory _SettingsCard.toggle({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return _SettingsCard(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: Switch(
        value: value,
        activeColor: Colors.deepOrange,
        onChanged: onChanged,
      ),
    );
  }

  factory _SettingsCard.action({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required Color buttonColor,
    required VoidCallback onPressed,
  }) {
    return _SettingsCard(
      icon: icon,
      title: title,
      subtitle: subtitle,
      trailing: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: buttonColor,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Text(
          buttonText,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 1,
      child: ListTile(
        leading: Icon(icon, color: Colors.deepOrange),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: trailing,
      ),
    );
  }
}
