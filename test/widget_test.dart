import 'package:flutter_test/flutter_test.dart';

import 'package:bhoomi_setu/core/auth/admin_authenticator.dart';
import 'package:bhoomi_setu/core/nlp/issue_parser.dart';
import 'package:bhoomi_setu/data/demo_repository.dart';
import 'package:bhoomi_setu/models/admin_profile.dart';
import 'package:bhoomi_setu/providers/app_state_provider.dart';

void main() {
  test('IssueParser detects English water issue', () {
    final parsed = IssueParser.parse('Water pipe is leaking near the school for 3 days');
    expect(parsed.urgencyScore, greaterThanOrEqualTo(1));
    expect(parsed.description, isNotEmpty);
  });

  test('demo authentication rejects a wrong passcode', () async {
    await expectLater(
      AdminAuthenticator.signIn(
        profile: AdminProfile.harshan,
        password: 'not-the-passcode',
        live: false,
      ),
      throwsA(isA<AdminAuthException>()),
    );
  });

  test('admin sign-in opens the workspace only with the demo passcode', () async {
    final state = AppState(DemoRepository());
    await state.initialize();

    await expectLater(
      state.signInAdmin(AdminProfile.gagan, 'wrong'),
      throwsA(isA<AdminAuthException>()),
    );
    expect(state.role, isNull);

    final warning = await state.signInAdmin(
      AdminProfile.gagan,
      AdminProfile.gagan.demoPassword,
    );
    expect(state.isAdmin, isTrue);
    expect(state.adminProfile, AdminProfile.gagan);
    expect(warning, isNotNull);
  });

  test('per-asset repair estimates ignore operational assets', () async {
    final state = AppState(DemoRepository());
    await state.initialize();

    final damaged = state.assets.firstWhere((asset) => asset.isDamaged);
    final operational = state.assets.firstWhere((asset) => !asset.isDamaged);

    expect(state.estimateForAsset(damaged).total, greaterThan(0));
    expect(state.estimateForAsset(operational).total, 0);
  });
}
