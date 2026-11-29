import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/app/l10n/app_localizations.dart';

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
}
