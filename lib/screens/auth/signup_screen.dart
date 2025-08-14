// ignore_for_file: unnecessary_import, avoid_print

import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lifelens1/screens/home_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  int step = 0;
  bool isLoading = false;

  // Step 1
  String? firstName, lastName, email, username, password, repeatPassword;

  // Step 2
  String? selectedDay, selectedMonth, selectedYear, phone, selectedQuestion, answer;
  final List<String> days = List.generate(31, (i) => (i + 1).toString());
  final List<String> months = List.generate(12, (i) => (i + 1).toString());
  final List<String> years = List.generate(40, (i) => (1980 + i).toString());
  final List<String> questions = [
    "What's your pet's name?",
    "Favorite color?",
    "Mother’s maiden name?"
  ];

  // Step 3
  File? avatarFile;
  Uint8List? avatarFileBytes;
  String? bio, location, interests;

  final supabase = Supabase.instance.client;

  void _pickAvatar() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      if (kIsWeb) {
        avatarFileBytes = await pickedFile.readAsBytes();
        setState(() => avatarFile = null);
      } else {
        setState(() => avatarFile = File(pickedFile.path));
      }
    }
  }

  Future<String?> _uploadAvatar(String uid) async {
    if (avatarFile == null && avatarFileBytes == null) return null;
    final fileExt = kIsWeb ? "png" : avatarFile!.path.split('.').last;
    final fileName = 'avatars/$uid.$fileExt';

    try {
      if (kIsWeb) {
        await supabase.storage.from('avatars').uploadBinary(fileName, avatarFileBytes!);
      } else {
        await supabase.storage.from('avatars').upload(fileName, avatarFile!);
      }
      return supabase.storage.from('avatars').getPublicUrl(fileName);
    } catch (e) {
      print("Supabase upload error: $e");
      return null;
    }
  }

  void _nextStep() async {
    if (!_formKey.currentState!.validate()) return;

    if (step < 2) {
      setState(() => step++);
      return;
    }

    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email!,
        password: password!,
      );
      final uid = credential.user!.uid;
      final avatarUrl = await _uploadAvatar(uid);

      final userData = {
        'uid': uid,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'username': username,
        'password': password,
        'dob': '$selectedDay/$selectedMonth/$selectedYear',
        'phone': phone,
        'securityQuestion': selectedQuestion,
        'answer': answer,
        'bio': bio ?? '',
        'location': location ?? '',
        'interests': interests ?? '',
        'avatar': avatarUrl ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'friends': [],
        'friendRequests': {'outgoing': [], 'incoming': []},
        'settings_notifications': true,
      };

      await FirebaseFirestore.instance.collection('users').doc(uid).set(userData);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Account created successfully!")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  Widget _stepHeader() {
    // Custom title + description under slider
    final titles = [
      "Create your account",
      "Secure your profile",
      "Set up your profile"
    ];
    final subtitles = [
      "Fill in your personal details to get started.",
      "Add your date of birth and security details.",
      "Upload a profile picture and share about yourself."
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titles[step],
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          subtitles[step],
          style: const TextStyle(fontSize: 14, color: Colors.black),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFC727),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Text(
                    "Step ${step + 1} of 3",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: LinearProgressIndicator(
                      value: (step + 1) / 3,
                      backgroundColor: Colors.grey[300],
                      color: Colors.black,
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _stepHeader(), // <-- Added title + description here
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: Form(
                  key: _formKey,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 400),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                    child: SingleChildScrollView(
                      key: ValueKey(step),
                      child: Column(
                        children: [
                          if (step == 0) ..._buildBasicInfo(),
                          if (step == 1) ..._buildSecurityInfo(),
                          if (step == 2) ..._buildProfileInfo(),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFC727),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),git commigi
                              ),
                              onPressed: isLoading ? null : _nextStep,
                              child: isLoading
                                  ? const CircularProgressIndicator(color: Colors.black)
                                  : Text(
                                      step < 2 ? "Next" : "Create Account",
                                      style: const TextStyle(color: Colors.black),
                                    ),
                            ),
                          ),
                          if (step > 0)
                            TextButton(
                              onPressed: () => setState(() => step--),
                              child: const Text("Back"),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildBasicInfo() => [
        TextFormField(
          decoration: const InputDecoration(labelText: "First Name", border: OutlineInputBorder()),
          onChanged: (val) => firstName = val,
          validator: (val) => val == null || val.isEmpty ? "Enter first name" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Last Name", border: OutlineInputBorder()),
          onChanged: (val) => lastName = val,
          validator: (val) => val == null || val.isEmpty ? "Enter last name" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder()),
          onChanged: (val) => email = val,
          validator: (val) => val == null || !val.contains('@') ? "Enter valid email" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Username", border: OutlineInputBorder()),
          onChanged: (val) => username = val,
          validator: (val) => val == null || val.isEmpty ? "Enter username" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Password", border: OutlineInputBorder()),
          obscureText: true,
          onChanged: (val) => password = val,
          validator: (val) => val == null || val.length < 6 ? "Password too short" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Repeat Password", border: OutlineInputBorder()),
          obscureText: true,
          onChanged: (val) => repeatPassword = val,
          validator: (val) => val != password ? "Passwords do not match" : null,
        ),
      ];

  List<Widget> _buildSecurityInfo() => [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField(
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Day"),
                items: days.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => selectedDay = val,
                validator: (val) => val == null ? "Select day" : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField(
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Month"),
                items: months.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => selectedMonth = val,
                validator: (val) => val == null ? "Select month" : null,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField(
                decoration: const InputDecoration(border: OutlineInputBorder(), labelText: "Year"),
                items: years.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => selectedYear = val,
                validator: (val) => val == null ? "Select year" : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Phone Number", border: OutlineInputBorder()),
          keyboardType: TextInputType.phone,
          onChanged: (val) => phone = val,
          validator: (val) => val == null || val.length < 7 ? "Enter valid phone" : null,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField(
          decoration: const InputDecoration(labelText: "Security Question", border: OutlineInputBorder()),
          items: questions.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (val) => selectedQuestion = val,
          validator: (val) => val == null ? "Select question" : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Answer", border: OutlineInputBorder()),
          onChanged: (val) => answer = val,
          validator: (val) => val == null || val.isEmpty ? "Enter answer" : null,
        ),
      ];

  List<Widget> _buildProfileInfo() => [
        GestureDetector(
          onTap: _pickAvatar,
          child: Container(
            height: 150,
            width: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: kIsWeb
                ? (avatarFileBytes != null
                    ? Image.memory(avatarFileBytes!, fit: BoxFit.cover)
                    : const Center(child: Text("Tap to select Avatar")))
                : (avatarFile != null
                    ? Image.file(avatarFile!, fit: BoxFit.cover)
                    : const Center(child: Text("Tap to select Avatar"))),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Bio", border: OutlineInputBorder()),
          maxLines: 3,
          onChanged: (val) => bio = val,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Location", border: OutlineInputBorder()),
          onChanged: (val) => location = val,
        ),
        const SizedBox(height: 12),
        TextFormField(
          decoration: const InputDecoration(labelText: "Interests", border: OutlineInputBorder()),
          onChanged: (val) => interests = val,
        ),
      ];
}
