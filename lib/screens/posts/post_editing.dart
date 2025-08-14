// ignore_for_file: use_super_parameters

import 'package:flutter/material.dart';

class PostEditorPage extends StatelessWidget {
  final List selected;
  const PostEditorPage({Key? key, required this.selected}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Post Editor Test')),
      body: Center(child: Text('Received ${selected.length} items')),
    );
  }
}
