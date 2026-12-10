import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/theme/app_theme.dart';
import 'package:subtrack/core/widgets/subscription_widgets.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';

double contrast(Color a, Color b) =>
    (math.max(a.computeLuminance(), b.computeLuminance()) + .05) /
    (math.min(a.computeLuminance(), b.computeLuminance()) + .05);

void main() {
  for (final nord in [false, true]) {
    for (final brightness in Brightness.values) {
      final name = '${nord ? 'Nord' : 'Rain'} ${brightness.name}';
      final theme = AppTheme.build(brightness, nord: nord);
      test('$name controls retain readable text and mobile touch targets', () {
        final colors = theme.colorScheme;
        expect(
          contrast(colors.onSurface, colors.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(colors.onSurfaceVariant, colors.surface),
          greaterThanOrEqualTo(4.5),
        );
        final button = theme.filledButtonTheme.style!;
        for (final states in [
          <WidgetState>{},
          {WidgetState.pressed},
          {WidgetState.hovered},
        ]) {
          expect(
            contrast(
              colors.onPrimary,
              button.backgroundColor!.resolve(states)!,
            ),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(
          button.minimumSize!.resolve({})!.height,
          greaterThanOrEqualTo(48),
        );
      });
      testWidgets('$name status badges meet AA contrast', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  for (final status in SubscriptionStatus.values)
                    CategoryBadge(label: status.label, status: status),
                ],
              ),
            ),
          ),
        );
        for (final status in SubscriptionStatus.values) {
          final text = tester.widget<Text>(find.text(status.label));
          final badge = find
              .ancestor(
                of: find.text(status.label),
                matching: find.byType(Container),
              )
              .first;
          final decoration =
              tester.widget<Container>(badge).decoration! as BoxDecoration;
          final background = Color.alphaBlend(
            decoration.color!,
            theme.colorScheme.surface,
          );
          expect(
            contrast(text.style!.color!, background),
            greaterThanOrEqualTo(4.5),
            reason: status.label,
          );
        }
      });
    }
  }
}
