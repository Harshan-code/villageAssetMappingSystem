import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import '../../models/admin_profile.dart';

/// Identifies where an administrator's credentials were verified.
enum AdminAuthSource { supabase, demo }

/// Successful credential verification.
class AdminAuthResult {
  const AdminAuthResult({
    required this.source,
    this.userId,
    this.warning,
  });

  final AdminAuthSource source;

  /// Supabase Auth user id, when the live backend verified the session.
  final String? userId;

  /// Optional notice shown to the operator after a fallback sign-in.
  final String? warning;
}

/// A sign-in failure with an operator-friendly message.
class AdminAuthException implements Exception {
  const AdminAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Verifies administrator credentials against Supabase Auth when the live
/// backend is available, and against the per-profile demo passcode otherwise.
class AdminAuthenticator {
  const AdminAuthenticator._();

  static Future<AdminAuthResult> signIn({
    required AdminProfile profile,
    required String password,
    required bool live,
  }) async {
    if (password.isEmpty) {
      throw const AdminAuthException('Enter your password to continue.');
    }

    if (live) {
      try {
        final response =
            await supabase.Supabase.instance.client.auth.signInWithPassword(
          email: profile.email,
          password: password,
        );
        if (response.session == null) {
          throw const AdminAuthException(
            'Supabase did not return a session. Confirm the account email and try again.',
          );
        }
        return AdminAuthResult(
          source: AdminAuthSource.supabase,
          userId: response.user?.id,
        );
      } on supabase.AuthException catch (error) {
        throw AdminAuthException(_describe(error));
      } on AdminAuthException {
        rethrow;
      } catch (_) {
        throw const AdminAuthException(
          'Could not reach Supabase Auth. Check your connection and try again.',
        );
      }
    }

    if (password != profile.demoPassword) {
      throw const AdminAuthException(
        'Incorrect passcode for this administrator profile.',
      );
    }

    return const AdminAuthResult(
      source: AdminAuthSource.demo,
      warning:
          'Offline demo sign-in. Supabase Auth verifies credentials when the live backend is available.',
    );
  }

  /// Clears the Supabase session without masking a local sign-out.
  static Future<void> signOut() async {
    try {
      await supabase.Supabase.instance.client.auth.signOut();
    } catch (_) {
      // The caller still clears local session state when the network is down.
    }
  }

  static String _describe(supabase.AuthException error) {
    switch (error.code) {
      case 'invalid_credentials':
        return 'Invalid email or password. Live mode checks Supabase Auth users.';
      case 'email_not_confirmed':
        return 'Email not confirmed. Confirm this user in Supabase → Authentication → Users.';
      case 'user_not_found':
        return 'No Supabase Auth user exists for this profile. Create it under Authentication → Users.';
      case 'too_many_requests':
      case 'over_request_rate_limit':
        return 'Too many attempts. Wait a minute and try again.';
      default:
        final message = error.message.trim();
        return message.isEmpty
            ? 'Sign-in failed. Please check your credentials and try again.'
            : message;
    }
  }
}
