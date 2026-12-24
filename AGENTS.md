# Agent guidance

## Project architecture

- This is a Flutter app. `lib/main.dart` wires `AuthProvider` through `provider` and uses `AuthWrapper` to select the phone-input, OTP-verification, or home screen from auth state.
- Keep auth state and transitions in `lib/providers/auth_provider.dart`; the provider delegates OTP operations to `lib/services/otp_auth_service.dart`. Screens live in `lib/screens/`, reusable UI in `lib/widgets/`, and the session model in `lib/models/user_model.dart`.
- The OTP service is a local demo, not a real SMS or backend integration. It simulates latency, uses fixed OTP `123456`, expires codes after five minutes, and creates demo IDs/session tokens. Do not treat this flow as production authentication.

## Validation and tests

- Use the standard Flutter workflow: `flutter pub get`, `flutter analyze`, and `flutter test`.
- Run an individual test with `flutter test test/auth_provider_test.dart` or `flutter test test/widget_test.dart`.
- Provider auth-state and OTP behavior are covered in `test/auth_provider_test.dart`; the initial app render is checked in `test/widget_test.dart`.
- Follow the lint configuration in `analysis_options.yaml` (Flutter lints with `avoid_print` enabled).

