import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:yaadein/main.dart';
import 'package:yaadein/models/user_item.dart';
import 'package:yaadein/models/user_model.dart';
import 'package:yaadein/models/user_profile.dart';
import 'package:yaadein/providers/auth_provider.dart';
import 'package:yaadein/screens/home_screen.dart';
import 'package:yaadein/services/user_item_service.dart';
import 'package:yaadein/services/otp_auth_service.dart';
import 'package:yaadein/services/user_profile_service.dart';

void main() {
  testWidgets('India phone login is the initial screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      YaadeinApp(authService: SignedOutFakeOtpAuthService()),
    );

    expect(find.text('Send Verification Code'), findsOneWidget);
    expect(find.text('+91'), findsOneWidget);
    expect(find.byType(TextFormField), findsOneWidget);
  });

  testWidgets('Lost & Found and Health tabs support add and inline edit', (
    WidgetTester tester,
  ) async {
    final provider = _authenticatedProvider();
    final itemService = FakeUserItemService();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(home: HomeScreen(itemService: itemService)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lost & Found'), findsOneWidget);
    expect(find.text('Health'), findsOneWidget);
    expect(find.text('Asha Sharma'), findsOneWidget);
    expect(find.text('Add row'), findsOneWidget);

    await tester.tap(find.text('Add row'));
    await tester.pumpAndSettle();
    expect(find.text('Add Lost & Found item'), findsOneWidget);
    await tester.enterText(_formField('Item'), 'Blue umbrella');
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Blue umbrella'), findsOneWidget);

    await tester.tap(find.text('Blue umbrella'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Lost & Found item'), findsOneWidget);
    await tester.enterText(_formField('Item'), 'Red umbrella');
    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Red umbrella'), findsOneWidget);
    expect(itemService.lastCategory, UserItemCategory.lostAndFound);

    await tester.tap(find.text('Health'));
    await tester.pumpAndSettle();
    expect(
      find.text('No items yet. Add a row to get started.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Add row'));
    await tester.pumpAndSettle();
    expect(find.text('Add Health item'), findsOneWidget);
    expect(find.text('Symptom Detail'), findsOneWidget);
    expect(find.text('Age'), findsOneWidget);
    expect(find.text('Recommended By'), findsOneWidget);
    await tester.tap(find.byTooltip('Back to Health'));
    await tester.pumpAndSettle();
    provider.dispose();
  });

  testWidgets('Profile shows all user fields and holds logout/edit actions', (
    WidgetTester tester,
  ) async {
    final provider = _authenticatedProvider(
      profile: const UserProfile(
        uid: 'user-123',
        mobileNumber: '+919876543210',
        name: 'Asha Sharma',
        flat: '12B',
        society: 'Green Homes',
        state: 'Maharashtra',
        country: 'India',
        pincode: '400001',
        gender: 'Female',
        email: 'asha@example.com',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: provider,
        child: MaterialApp(
          home: HomeScreen(itemService: FakeUserItemService()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Logout'), findsNothing);

    await tester.tap(find.byTooltip('View or edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('+919876543210'), findsOneWidget);
    expect(find.text('12B'), findsOneWidget);
    expect(find.text('Green Homes'), findsOneWidget);
    expect(find.text('Maharashtra'), findsOneWidget);
    expect(find.text('400001'), findsOneWidget);
    expect(find.text('asha@example.com'), findsOneWidget);
    expect(find.byTooltip('Logout'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit profile'));
    await tester.pumpAndSettle();
    expect(find.text('Edit profile'), findsOneWidget);
    expect(find.text('Verified mobile number *'), findsOneWidget);
    expect(find.text('+919876543210'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextFormField &&
            widget.controller?.text == '+919876543210',
      ),
      findsNothing,
    );
    provider.dispose();
  });
}

Finder _formField(String label) => find.ancestor(
      of: find.text(label),
      matching: find.byType(TextFormField),
    );

class SignedOutFakeOtpAuthService extends OtpAuthService {
  @override
  UserModel? get currentUser => null;

  @override
  Stream<UserModel?> get authStateChanges => const Stream.empty();
}

AuthProvider _authenticatedProvider({
  UserProfile profile = const UserProfile(
    uid: 'user-123',
    mobileNumber: '+919876543210',
    name: 'Asha Sharma',
  ),
}) => AuthProvider(
  authService: SignedInFakeOtpAuthService(),
  profileService: FakeUserProfileService(profile),
);

class SignedInFakeOtpAuthService extends OtpAuthService {
  final _user = UserModel(
    id: 'user-123',
    phoneNumber: '+919876543210',
    loginTime: DateTime(2026),
  );

  @override
  UserModel? get currentUser => _user;

  @override
  Stream<UserModel?> get authStateChanges => const Stream.empty();
}

class FakeUserProfileService extends UserProfileService {
  FakeUserProfileService(this.profile);

  final UserProfile profile;

  @override
  Future<UserProfile?> loadProfile({
    required String uid,
    required String verifiedMobileNumber,
  }) async => profile;
}

class FakeUserItemService extends UserItemService {
  final itemsByCategory = <UserItemCategory, List<UserItem>>{};
  UserItemCategory? lastCategory;
  int _nextId = 0;

  @override
  Future<List<UserItem>> loadItems({
    required String uid,
    required UserItemCategory category,
  }) async => List.unmodifiable(itemsByCategory[category] ?? const []);

  @override
  Future<UserItem> saveItem({
    required String uid,
    required UserItemCategory category,
    required String item,
    String? itemId,
    String description = '',
    String locationDetails = '',
    DateTime? reminderAt,
    String reminderFrequency = '',
    String symptomDetail = '',
    int? age,
    String patient = '',
    String medicine = '',
    num? quantity,
    String recommendedBy = '',
  }) async {
    lastCategory = category;
    final items = itemsByCategory.putIfAbsent(category, () => []);
    final id = itemId ?? 'item-${_nextId++}';
    final saved = UserItem(
      id: id,
      item: item.trim(),
      description: description.trim(),
      locationDetails: locationDetails.trim(),
      reminderAt: reminderAt,
      reminderFrequency: reminderFrequency,
      symptomDetail: symptomDetail.trim(),
      age: age,
      patient: patient.trim(),
      medicine: medicine.trim(),
      quantity: quantity,
      recommendedBy: recommendedBy.trim(),
    );
    final index = items.indexWhere((candidate) => candidate.id == id);
    if (index == -1) {
      items.add(saved);
    } else {
      items[index] = saved;
    }
    return saved;
  }
}
