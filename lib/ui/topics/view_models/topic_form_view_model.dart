import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:tendra/data/repositories/firestore_write.dart';
import 'package:tendra/data/repositories/topic_repository.dart';
import 'package:tendra/domain/models/topic.dart';
import 'package:tendra/ui/core/view_models/form_status.dart';

/// ViewModel for the Add / Edit Topic form (Figma S16).
///
/// CREATE when [save] gets no topicId, UPDATE when it does.
class TopicFormViewModel extends Notifier<FormStatus> {
  TopicFormViewModel(this.examId);

  /// The parent exam. A topic always stays with the exam it was created in.
  final String examId;

  @override
  FormStatus build() => FormStatus.idle;

  /// Returns the outcome, or null if saving failed (the error message is
  /// then in [state]).
  Future<WriteOutcome?> save({
    String? topicId,
    required TopicInput input,
  }) async {
    if (state.isSubmitting) return null;
    state = FormStatus.submitting;
    try {
      final repository = ref.read(topicRepositoryProvider);
      final outcome = topicId == null
          ? await repository.createTopic(examId, input)
          : await repository.updateTopic(examId, topicId, input);
      if (ref.mounted) state = FormStatus.idle;
      return outcome;
    } on DataException catch (e) {
      if (ref.mounted) state = FormStatus(errorMessage: e.message);
      return null;
    }
  }
}

final topicFormViewModelProvider = NotifierProvider.autoDispose
    .family<TopicFormViewModel, FormStatus, String>(TopicFormViewModel.new);
