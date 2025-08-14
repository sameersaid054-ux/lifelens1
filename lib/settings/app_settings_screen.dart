import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppSettingsScreen extends StatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  State<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends State<AppSettingsScreen> {
  bool notifications = true;
  bool darkMode = false;
  bool autoUpdate = true;

  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    loadSettings();
  }

  Future<void> loadSettings() async {
    final user = _auth.currentUser;
    if (user != null) {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data() ?? {};
      setState(() {
        notifications = data['settings_notifications'] ?? true;
        darkMode = data['settings_darkMode'] ?? false;
        autoUpdate = data['settings_autoUpdate'] ?? true;
      });
    }
  }

  Future<void> updateSetting(String key, bool value) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).update({
        key: value,
      });
    }
  }

  Widget buildToggleTile(String title, bool value, Function(bool) onChanged) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        value: value,
        onChanged: (val) {
          onChanged(val);
        },
        activeColor: Colors.green,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Settings')),
      body: ListView(
        children: [
          buildToggleTile("Enable Notifications", notifications, (val) {
            setState(() => notifications = val);
            updateSetting("settings_notifications", val);
          }),
          buildToggleTile("Dark Mode", darkMode, (val) {
            setState(() => darkMode = val);
            updateSetting("settings_darkMode", val);
          }),
          buildToggleTile("Auto Update", autoUpdate, (val) {
            setState(() => autoUpdate = val);
            updateSetting("settings_autoUpdate", val);
          }),
        ],
      ),
    );
  }
}
