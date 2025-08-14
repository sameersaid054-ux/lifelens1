import 'package:flutter/material.dart';
import 'auth_gate.dart';  // Import the new AuthGate widget

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  int _currentPage = 0;

  final List<_OnboardingItem> _pages = [
    _OnboardingItem(
      image: 'assets/images/onboarding1.png',
      title: 'Capture with Feeling',
      description:
      'LifeLens understands your mood and enhances every photo with AI-driven filters, music, and captions — tailored to your vibe.',
    ),
    _OnboardingItem(
      image: 'assets/images/onboarding2.png',
      title: 'Chat in Your Own Vibe',
      description:
      'Send emotion-rich messages, join themed group threads, or fade into deep conversations — all in real time.',
    ),
    _OnboardingItem(
      image: 'assets/images/onboarding3.png',
      title: 'Video Calls Reimagined',
      description:
      'Play games, wear AR masks, run live polls — connect beyond words with LifeLens’s immersive video chat.',
    ),
    _OnboardingItem(
      image: 'assets/images/onboarding4.png',
      title: 'Smarter Social, Powered by AI',
      description:
      'Let LensAI help you post smarter, find your vibe-mates, and relive memories as they evolve.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(_fadeController);
    _fadeController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
    _fadeController.reset();
    _fadeController.forward();
  }

  void _goNext() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    }
  }

  void _skip() {
    // Navigate to AuthGate instead of HomeScreen directly
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthGate()));
  }

  void _getStarted() {
    // Navigate to AuthGate instead of HomeScreen directly
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthGate()));
  }

  Widget _buildPageIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_pages.length, (index) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 5.0),
          height: 8.0,
          width: _currentPage == index ? 20.0 : 8.0,
          decoration: BoxDecoration(
            color: _currentPage == index ? Colors.orange : Colors.grey[400],
            borderRadius: BorderRadius.circular(5.0),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentPage == _pages.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: _pages.length,
              onPageChanged: _onPageChanged,
              itemBuilder: (_, index) {
                final page = _pages[index];
                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: Padding(
                    padding: const EdgeInsets.all(30.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          page.image,
                          height: 250,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 40),
                        Text(
                          page.title,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                        const SizedBox(height: 40),
                        _buildPageIndicator(),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 30.0, vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (!isLastPage)
                  TextButton(
                    onPressed: _skip,
                    child: const Text("Skip", style: TextStyle(color: Colors.grey)),
                  ),
                if (!isLastPage)
                  ElevatedButton(
                    onPressed: _goNext,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                    ),
                    child: const Text('Next'),
                  ),
                if (isLastPage)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _getStarted,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Get Started',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class _OnboardingItem {
  final String image;
  final String title;
  final String description;

  _OnboardingItem({
    required this.image,
    required this.title,
    required this.description,
  });
}
