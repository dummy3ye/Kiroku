import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:window_manager/window_manager.dart';

import '../data/db.dart';

class DesktopWindowState with WindowListener {
  DesktopWindowState._();

  static final DesktopWindowState _instance = DesktopWindowState._();
  static const String _settingKey = 'desktop_window_bounds';
  static const Size _minimumSize = Size(480, 640);

  static bool get _isDesktop =>
      defaultTargetPlatform == TargetPlatform.windows ||
      defaultTargetPlatform == TargetPlatform.linux ||
      defaultTargetPlatform == TargetPlatform.macOS;

  static Future<void> initialize() async {
    if (!_isDesktop) return;

    await windowManager.ensureInitialized();
    final bounds = _decodeBounds(await Db.I.getSetting(_settingKey));
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(minimumSize: _minimumSize),
      () async {
        if (bounds != null) await windowManager.setBounds(bounds);
        await windowManager.show();
        await windowManager.focus();
      },
    );
    windowManager.addListener(_instance);
    await windowManager.setPreventClose(true);
  }

  @override
  void onWindowClose() {
    unawaited(_saveBoundsAndClose());
  }

  Future<void> _saveBoundsAndClose() async {
    try {
      final bounds = await windowManager.getBounds();
      await Db.I.setSetting(
        _settingKey,
        jsonEncode(<double>[
          bounds.left,
          bounds.top,
          bounds.width,
          bounds.height,
        ]),
      );
    } finally {
      await windowManager.setPreventClose(false);
      await windowManager.destroy();
    }
  }

  static Rect? _decodeBounds(String? encoded) {
    if (encoded == null) return null;
    try {
      final values = (jsonDecode(encoded) as List<dynamic>)
          .map((value) => (value as num).toDouble())
          .toList();
      if (values.length != 4 ||
          values.any((value) => !value.isFinite) ||
          values[2] < _minimumSize.width ||
          values[3] < _minimumSize.height) {
        return null;
      }
      return Rect.fromLTWH(values[0], values[1], values[2], values[3]);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}
