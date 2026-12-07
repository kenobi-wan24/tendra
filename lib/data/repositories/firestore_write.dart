import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

/// A save or delete problem, with a message that is safe to show the
/// student.
class DataException implements Exception {
  const DataException(this.message);
  final String message;

  @override
  String toString() => 'DataException: $message';
}

/// What happened to a write.
class WriteOutcome {
  const WriteOutcome({required this.id, this.queuedOffline = false});

  /// Id of the document that was written.
  final String id;

  /// True when the server did not confirm the write in time (usually no
  /// internet). Firestore keeps the change on the phone and sends it when
  /// the connection returns.
  final bool queuedOffline;
}

/// How long to wait for the server before telling the student that the
/// change will sync later.
const firestoreWriteTimeout = Duration(seconds: 10);

/// Waits for a Firestore write and turns problems into [DataException]s.
///
/// Firestore saves changes on the phone immediately and only completes the
/// write's Future when the server confirms it. Offline, that may never
/// happen, so after [firestoreWriteTimeout] we stop waiting and report
/// `queuedOffline` instead of leaving a spinner on screen forever.
Future<WriteOutcome> awaitFirestoreWrite(
  String id,
  Future<void> write, {
  required String failureMessage,
}) async {
  try {
    await write.timeout(firestoreWriteTimeout);
    return WriteOutcome(id: id);
  } on TimeoutException {
    return WriteOutcome(id: id, queuedOffline: true);
  } on FirebaseException catch (e) {
    throw DataException(firestoreErrorMessage(e.code, failureMessage));
  } catch (_) {
    throw DataException('$failureMessage Try again.');
  }
}

/// Turns Firestore errors on a live list (READ) into [DataException]s with
/// a message that says what actually went wrong.
Stream<T> mapFirestoreReadErrors<T>(Stream<T> stream, String what) {
  return stream.transform(
    StreamTransformer<T, T>.fromHandlers(
      handleError: (error, stackTrace, sink) {
        final code = error is FirebaseException ? error.code : '';
        final message = switch (code) {
          'permission-denied' =>
            'Firestore refused access to your $what. The security rules may '
                'not allow it yet, or you were signed out.',
          'unavailable' =>
            'The server can\'t be reached. Check your connection, then try '
                'again.',
          _ => 'Your $what could not be loaded. Try again.',
        };
        sink.addError(DataException(message), stackTrace);
      },
    ),
  );
}

/// Plain-language text for common Firestore error codes.
String firestoreErrorMessage(String code, String failureMessage) {
  switch (code) {
    case 'permission-denied':
      return '$failureMessage Firestore refused the change: the security '
          'rules may not allow it yet, or you were signed out.';
    case 'not-found':
      return '$failureMessage It may have been deleted already.';
    case 'unavailable':
      return '$failureMessage The server can\'t be reached. Check your '
          'connection and try again.';
    default:
      return '$failureMessage Try again.';
  }
}
