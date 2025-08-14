import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:vibration/vibration.dart';

class NotificationUtil {
  static final AudioPlayer _player = AudioPlayer();

  /// Plays a notification sound and vibrates (if supported)
  static Future<void> playNotificationSound() async {
    try {
      // Play sound from assets
      await _player.play(AssetSource('sounds/notify.mp3'));

      // Only vibrate if not web and device supports vibration
      if (!kIsWeb && (await Vibration.hasVibrator() ?? false)) {
        Vibration.vibrate(duration: 100);
      }
    } catch (e) {
      debugPrint('Error playing notification: $e');
    }
  }
}
