import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

bool get usesMetaModifier => defaultTargetPlatform == TargetPlatform.macOS;

SingleActivator primaryShortcut(LogicalKeyboardKey key) =>
    SingleActivator(key, control: !usesMetaModifier, meta: usesMetaModifier);

String get primaryModifierLabel => usesMetaModifier ? 'Cmd' : 'Ctrl';
