import '../model/checkin.dart';

String? extractLatestNextAction(Iterable<CheckIn> checkIns) {
  final newestFirst = checkIns.toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  for (final checkIn in newestFirst) {
    final lines = checkIn.text.split('\n');
    for (var index = 0; index < lines.length; index++) {
      final match = RegExp(
        r'^\s*Next\s*:\s*(.*)$',
        caseSensitive: false,
      ).firstMatch(lines[index]);
      if (match == null) continue;

      final inlineAction = match.group(1)!.trim();
      if (inlineAction.isNotEmpty) return inlineAction;
      for (final followingLine in lines.skip(index + 1)) {
        final action = followingLine.trim();
        if (action.isNotEmpty) return action;
      }
    }
  }
  return null;
}
