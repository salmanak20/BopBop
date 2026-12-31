import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';

/// Runs [action], translating provider errors into [BackendFailure].
Future<T> guardFirebase<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on Object catch (error) {
    throw failureFrom(error);
  }
}

BackendFailure failureFrom(Object error) {
  if (error is BackendFailure) return error;
  if (error is FirebaseFunctionsException) {
    final details = error.details;
    final reason = details is Map ? details['reason'] : null;
    // Our service always names a reason. Without one (or after a crash) the
    // answer came from the network or platform, so the outcome is unknown.
    if (reason is! String || reason == 'internal') {
      return error.code == 'unauthenticated'
          ? const BackendFailure(
              BackendFailureKind.signedOut,
              reason: 'authentication_required',
            )
          : const BackendFailure(
              BackendFailureKind.unreachable,
              reason: 'unreachable',
            );
    }
    return BackendFailure(switch (error.code) {
      'unauthenticated' => BackendFailureKind.signedOut,
      'permission-denied' => BackendFailureKind.forbidden,
      'not-found' => BackendFailureKind.notFound,
      'resource-exhausted' when reason == 'rate_limited' =>
        BackendFailureKind.rateLimited,
      'aborted' => BackendFailureKind.conflict,
      _ => BackendFailureKind.rejected,
    }, reason: reason);
  }
  if (error is FirebaseException) {
    return switch (error.code) {
      'permission-denied' => const BackendFailure(
        BackendFailureKind.forbidden,
        reason: 'not_a_member',
      ),
      'network-request-failed' ||
      'unavailable' ||
      'deadline-exceeded' => const BackendFailure(
        BackendFailureKind.unreachable,
        reason: 'unreachable',
      ),
      'too-many-requests' => const BackendFailure(
        BackendFailureKind.rateLimited,
        reason: 'rate_limited',
      ),
      final code => BackendFailure(BackendFailureKind.rejected, reason: code),
    };
  }
  return const BackendFailure(
    BackendFailureKind.unreachable,
    reason: 'unreachable',
  );
}
