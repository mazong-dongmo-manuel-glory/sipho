import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/app/l10n/app_localizations.dart';
import 'package:sipho/features/splash/presentation/splash_screen.dart';

void main() {
  testWidgets('the splash call to action stays sentence case', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('fr'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Text(AppLocalizations.of(context).splashCta),
        ),
      ),
    );

    expect(find.text('Faire le premier pas'), findsOneWidget);
    expect(find.text('FAIRE LE PREMIER PAS'), findsNothing);
  });

  testWidgets('splash shows the wordmark, tagline, and first-step button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          locale: Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SplashScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('sipho'), findsOneWidget);
    expect(find.textContaining('Fais-toi un cadeau'), findsOneWidget);
    expect(find.text('Faire le premier pas'), findsOneWidget);
  });
}
