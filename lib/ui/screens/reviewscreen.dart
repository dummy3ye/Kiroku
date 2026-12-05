import 'package:material_ui/material_ui.dart';

import '../../data/db.dart';
import '../components/dayreview.dart';
import '../components/screen.dart';

class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Screen(
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 40),
        child: DayReview(day: Db.I.dayKey()),
      ),
    );
  }
}
