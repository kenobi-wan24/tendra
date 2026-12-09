/// Every route path in one place, so Views never hard-code strings.
abstract final class Routes {
  // Signed-out screens.
  static const welcome = '/welcome';
  static const onboarding = '/onboarding';
  static const signIn = '/sign-in';
  static const signUp = '/sign-up';
  static const forgotPassword = '/forgot-password';

  /// Screens a signed-out student is allowed to see.
  static const signedOutPages = {
    welcome,
    onboarding,
    signIn,
    signUp,
    forgotPassword,
  };

  // Bottom-navigation tabs.
  static const home = '/home';
  static const plan = '/plan';
  static const progress = '/progress';
  static const profile = '/profile';

  // Full-screen pages opened above the tabs.

  /// The exam list ("Your exams"), opened from the Plan tab.
  static const exams = '/exams';
  static const newExam = '/exams/new';

  /// Study times: the usual week plus date changes.
  static const availability = '/availability';

  /// Generate a study plan: choose exams, review, save.
  static const generatePlan = '/study-plan/new';

  /// The focus timer for one session (M8).
  static String focusSession(String sessionId) => '/session/$sessionId';

  /// Find new times for missed or partly done sessions (M19, M24).
  static const recovery = '/recovery';

  static String examTopics(String examId) => '/exams/$examId/topics';
  static String newTopic(String examId) => '/exams/$examId/topics/new';
  static String editTopic(String examId, String topicId) =>
      '/exams/$examId/topics/$topicId/edit';

  /// Debug builds only: every shared component with sample data.
  static const componentGallery = '/dev/components';
}
