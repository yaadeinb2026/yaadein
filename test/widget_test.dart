import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaadein/main.dart';
import 'package:yaadein/models/user_model.dart';
import 'package:yaadein/services/otp_auth_service.dart';

void main() {
  testWidgets('OTP Login Flow render test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      YaadeinApp(authService: FakeOtpAuthService()),
    );

    // Verify that Phone Input screen is displayed initial state.
    expect(find.text('Yaadein'), findsOneWidget);
    expect(find.text('Send Verification Code'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
    expect(find.text('+91'), findsOneWidget);
    expect(find.byWidgetPredicate((widget) => widget is DropdownButton), findsNothing);
  });
}

class FakeOtpAuthService extends OtpAuthService {
  @override
  UserModel? get currentUser => null;

  @override
  Stream<UserModel?> get authStateChanges => const Stream.empty();
}
