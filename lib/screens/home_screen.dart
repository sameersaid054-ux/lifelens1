import 'package:flutter/material.dart';
import 'package:lifelens1/screens/home/home_tab.dart';
import 'package:lifelens1/screens/home/stories_tab.dart'; // You can rename this file to lens_tab.dart if you want
import 'package:lifelens1/screens/home/moodcam_tab.dart';
import 'package:lifelens1/screens/home/chat_tab.dart';
import 'package:lifelens1/screens/home/profile_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
 
class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
final GlobalKey<StoriesTabState> _storiesTabKey = GlobalKey<StoriesTabState>();


  void _onItemTapped(int index) {
    // Notify StoriesTab of tab changes
    if (_selectedIndex == 1 && index != 1) {
      // Switching away from StoriesTab
      final state = _storiesTabKey.currentState;
      if (state != null && state.mounted) {
        state.onTabDeactivated();
      }
    } else if (_selectedIndex != 1 && index == 1) {
      // Switching to StoriesTab
      final state = _storiesTabKey.currentState;
      if (state != null && state.mounted) {
        state.onTabActivated();
      }
    }
    
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      const HomeTab(),
      StoriesTab(key: _storiesTabKey),
      const MoodCamTab(),
      const ChatTab(),
      const ProfileTab(),
    ];
    
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,  // Set background color to white here
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        indicatorColor: Theme.of(context).colorScheme.primary.withAlpha(26),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.auto_stories),
            label: 'Lens',  // Changed from 'Stories' to 'Lens'
          ),
          NavigationDestination(
            icon: Icon(Icons.camera_alt),
            label: 'MoodCam',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chat',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
