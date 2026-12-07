import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/exam_repository.dart';
import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/domain/models/exam.dart';
import 'package:tendra/ui/core/view_models/form_status.dart';

/// ViewModel for the Add Exam form (Figma S14).
class ExamFormViewModel extends Notifier<FormStatus> {
  @override
  FormStatus build() => FormStatus.idle;

  /// Saves a new exam. Returns the outcome, or null if saving failed (the
  /// error message is then in [state]).
  Future<WriteOutcome?> save(ExamInput input) async {
    if (state.isSubmitting) return null;
    state = FormStatus.submitting;
    try {
      final outcome = await ref.read(examRepositoryProvider).createExam(input);
      if (ref.mounted) state = FormStatus.idle;
      return outcome;
    } on DataException catch (e) {
      if (ref.mounted) state = FormStatus(errorMessage: e.message);
      return null;
    }
  }
}

final examFormViewModelProvider =
    NotifierProvider.autoDispose<ExamFormViewModel, FormStatus>(
      ExamFormViewModel.new,
    );
