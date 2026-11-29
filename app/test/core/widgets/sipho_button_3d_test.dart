import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sipho/core/widgets/sipho_button_3d.dart';

void main() {
  testWidgets('a long label wraps instead of overflowing', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: SiphoButton3D(
              label:
                  "Planifier à l'avance le nombre de sorties et le budget de chaque repas",
              textAlign: TextAlign.start,
              variant: SiphoButtonVariant.outline,
              onPressed: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('Planifier'), findsWidgets);
    final button = tester.getSize(find.byType(SiphoButton3D));
    expect(button.width, 320);
    expect(button.height, greaterThan(60));
  });
}
