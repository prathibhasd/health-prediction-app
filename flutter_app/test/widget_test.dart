import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:plasmagen_2026/main.dart';

// Mock Firebase
class MockFirebaseAppPlatform extends Mock implements FirebaseAppPlatform {}

void main() {
  setUpAll(() {
    // Mock Firebase initialization
    FirebasePlatform.instance = MockFirebasePlatform();
  });

  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const PlasmaGenApp(
      loggedIn: false,
      //policyReady: true,
    ));
    await tester.pump();

    // Should show either the splash screen or the login screen
    expect(find.byType(CupertinoActivityIndicator), findsWidgets);
  });
}

class MockFirebasePlatform extends Mock implements FirebasePlatform {
  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async {
    return MockFirebaseAppPlatform();
  }

  @override
  FirebaseAppPlatform app([String name = defaultFirebaseAppName]) {
    return MockFirebaseAppPlatform();
  }

  @override
  Future<List<FirebaseAppPlatform>> initializeApps({required FirebaseOptions options}) async {
    return [MockFirebaseAppPlatform()];
  }
}
