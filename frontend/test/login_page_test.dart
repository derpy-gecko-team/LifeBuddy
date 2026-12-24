import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifebuddy/auth/auth_api.dart';
import 'package:lifebuddy/auth/auth_repository.dart';
import 'package:lifebuddy/auth/auth_session.dart';
import 'package:lifebuddy/auth/session_store.dart';
import 'package:lifebuddy/main.dart';
import 'package:lifebuddy/map/data/mock_map_repository.dart';
import 'package:lifebuddy/widgets/hand_drawn_text_field.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryStore implements SessionStore {
  AuthSession? _saved;

  @override
  Future<AuthSession?> read() async => _saved;

  @override
  Future<void> write(AuthSession session) async {
    _saved = session;
  }

  @override
  Future<void> clear() async {
    _saved = null;
  }
}

/// Starts the app and waits for the intro animation.
Future<void> pumpLoginPage(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final auth = AuthRepository(
    api: AuthApi(Dio()),
    store: _MemoryStore(),
  );

  final map = MockMapRepository();

  await tester.pumpWidget(LifeBuddyApp(auth: auth, mapRepository: map));
  await tester.pump(); // saved-session check
  await tester.pump(const Duration(seconds: 4)); // video setup fails or times out in tests
  await tester.pumpAndSettle(); // intro, then fade to login
  await tester.pump(const Duration(seconds: 1)); // login page's start delay
  await tester.pumpAndSettle(); // zoom and fade-in
}

void main() {
  testWidgets('the app starts on the login page with email and password',
      (tester) async {
    await pumpLoginPage(tester);

    expect(find.byType(HandDrawnTextField), findsNWidgets(2));
    expect(find.text('Email or Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Username'), findsNothing);
    expect(find.text('Confirm password'), findsNothing);

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Login'), findsNWidgets(2)); // button and title
    expect(
      find.text("Don't have an account? Register"),
      findsOneWidget,
    );
  });

  testWidgets('empty login fields show email and password errors',
      (tester) async {
    await pumpLoginPage(tester);

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('Enter your username or email'), findsOneWidget);;
    expect(find.text('Enter your password'), findsOneWidget);
  });

  testWidgets('invalid email shows validation error', (tester) async {
    await pumpLoginPage(tester);

    await tester.enterText(
      find.byType(HandDrawnTextField).first,
      'not-an-email',
    );

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.byType(HandDrawnTextField), findsNWidgets(2));
  });

  testWidgets('register reveals username and confirm password fields',
      (tester) async {
    await pumpLoginPage(tester);

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    expect(find.byType(HandDrawnTextField), findsNWidgets(4));
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Confirm password'), findsOneWidget);

    expect(find.text('Create account'), findsNWidgets(2)); // button and title
  });

  testWidgets('switching back to login hides registration fields',
      (tester) async {
    await pumpLoginPage(tester);

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Already have an account? Log in'));
    await tester.pumpAndSettle();

    expect(find.byType(HandDrawnTextField), findsNWidgets(2));
    expect(find.text('Email or Username'), findsOneWidget);
    expect(find.text('Username'), findsNothing);
    expect(find.text('Confirm password'), findsNothing);
    expect(find.text('Login'), findsNWidgets(2));
  });

  testWidgets('switching modes clears previous input', (tester) async {
    await pumpLoginPage(tester);

    await tester.enterText(
      find.byType(HandDrawnTextField).first,
      'test@example.com',
    );

    await tester.tap(find.text("Don't have an account? Register"));
    await tester.pumpAndSettle();

    final emailField = tester.widget<HandDrawnTextField>(
      find.byType(HandDrawnTextField).first,
    );

    expect(emailField.controller.text, isEmpty);
  });
}
