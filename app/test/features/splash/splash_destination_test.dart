import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/features/splash/presentation/splash_screen.dart';

void main() {
  test('a finished account opens home, not the pitch', () {
    expect(
      destinationForSession(signedIn: true, onboardingDone: true),
      '/home',
    );
  });

  test('a signed-in account still in setup opens onboarding', () {
    expect(
      destinationForSession(signedIn: true, onboardingDone: false),
      '/onboarding',
    );
  });

  test('a signed-in account with an unreadable profile still skips the pitch', () {
    expect(
      destinationForSession(signedIn: true, onboardingDone: null),
      '/home',
    );
  });

  test('someone signed out stays on the pitch', () {
    expect(
      destinationForSession(signedIn: false, onboardingDone: null),
      isNull,
    );
  });
}
