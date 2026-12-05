import 'package:flutter_test/flutter_test.dart';
import 'package:kiroku/ui/breakpoints.dart';

void main() {
  test('window classes follow the compact and expanded boundaries', () {
    expect(windowClassForWidth(400), WindowClass.compact);
    expect(windowClassForWidth(599), WindowClass.compact);
    expect(windowClassForWidth(600), WindowClass.medium);
    expect(windowClassForWidth(700), WindowClass.medium);
    expect(windowClassForWidth(839), WindowClass.medium);
    expect(windowClassForWidth(840), WindowClass.expanded);
    expect(windowClassForWidth(1200), WindowClass.expanded);
  });
}
