import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/utils/clock.dart';

/// One row of the exam list, ready to draw.
class ExamListItem {
  const ExamListItem({required this.exam, required this.daysLeft});

  final Exam exam;

  /// Days from today to the exam (0 = today, negative = passed).
  final int daysLeft;

  /// "8 DAYS", "1 DAY", "TODAY" or "PASSED", for the card's eyebrow label.
  String get daysLabel {
    if (daysLeft < 0) return 'PASSED';
    if (daysLeft == 0) return 'TODAY';
    return daysLeft == 1 ? '1 DAY' : '$daysLeft DAYS';
  }
}

/// ViewModel for the Exams list (Figma S12).
///
/// Shows active exams only, soonest first, and updates live from Firestore.
class ExamsViewModel extends StreamNotifier<List<ExamListItem>> {
  @override
  Stream<List<ExamListItem>> build() {
    final now = ref.watch(clockProvider)();
    return ref
        .watch(examRepositoryProvider)
        .watchExams()
        .map(
          (exams) => [
            for (final exam in exams)
              if (exam.isActive)
                ExamListItem(exam: exam, daysLeft: exam.daysUntil(now)),
          ],
        );
  }
}

final examsViewModelProvider =
    StreamNotifierProvider.autoDispose<ExamsViewModel, List<ExamListItem>>(
      ExamsViewModel.new,
    );

/// A single exam by id, updated live (used by the Topics screens' headers).
final examByIdProvider = StreamProvider.autoDispose.family<Exam?, String>((
  ref,
  examId,
) {
  return ref.watch(examRepositoryProvider).watchExam(examId);
});
