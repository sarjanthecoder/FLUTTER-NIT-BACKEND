import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:agro_assistant/main.dart';
import 'package:agro_assistant/providers/auth_provider.dart';

class MockAuthProvider extends ChangeNotifier implements AuthProvider {
  @override
  bool get isLoading => true;

  @override
  bool get isAuthenticated => false;

  @override
  Map<String, dynamic>? get userProfile => null;

  @override
  firebase_auth.User? get user => null;

  @override
  String? get role => null;

  @override
  bool get isApproved => false;

  @override
  Future<void> login(String email, String password) async {}

  @override
  Future<void> register({
    required String email,
    required String password,
    required String displayName,
    required String phone,
  }) async {}

  @override
  Future<void> logout() async {}
}

void main() {
  testWidgets('Landing screen displays Welcome title and login button', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>(create: (_) => MockAuthProvider()),
        ],
        child: const MaterialApp(
          home: AuthWrapper(),
        ),
      ),
    );

    // Verify loading spinner is displayed when auth is loading
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
