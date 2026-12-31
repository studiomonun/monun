import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The guide can show either layout. Actual input always follows the device.
enum DesktopKeys {
  mac('Mac', '⌘', 'Option'),
  windows('Windows', 'Ctrl', 'Alt');

  const DesktopKeys(this.label, this.main, this.altName);
  final String label, main, altName;

  static DesktopKeys get device => switch (defaultTargetPlatform) {
        TargetPlatform.macOS || TargetPlatform.iOS => mac,
        _ => windows,
      };

  static bool primary(HardwareKeyboard keys) {
    if (keys.isAltPressed) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.windows || TargetPlatform.linux => keys.isControlPressed && !keys.isMetaPressed,
      TargetPlatform.macOS ||
      TargetPlatform.iOS =>
        keys.isMetaPressed && !keys.isControlPressed,
      _ => keys.isControlPressed || keys.isMetaPressed,
    };
  }

  String chord(String key) => this == windows ? 'Ctrl+$key' : '⌘ $key';
}
