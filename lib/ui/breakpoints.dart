import 'package:material_ui/material_ui.dart';

enum WindowClass { compact, medium, expanded }

const double compactBreakpoint = 600;
const double expandedBreakpoint = 840;
const double wideSummaryBreakpoint = 1200;

WindowClass windowClassForWidth(double width) {
  if (width < compactBreakpoint) return WindowClass.compact;
  if (width < expandedBreakpoint) return WindowClass.medium;
  return WindowClass.expanded;
}

extension WindowClassContext on BuildContext {
  WindowClass get windowClass =>
      windowClassForWidth(MediaQuery.sizeOf(this).width);
}
