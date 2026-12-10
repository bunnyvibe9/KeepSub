import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subtrack/app/app.dart';
import 'package:subtrack/app/router.dart';
import 'package:subtrack/core/database/app_database.dart';
import 'package:subtrack/core/database/database_provider.dart';
import 'package:subtrack/features/settings/providers/settings_provider.dart';
import 'package:subtrack/features/subscriptions/data/subscription_repository.dart';
import 'package:subtrack/features/subscriptions/domain/subscription_values.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 60)),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, Finder finder) async {
  if (find.byType(SnackBar).evaluate().isNotEmpty) {
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  }
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  late AppDatabase database;
  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => database.close());

  Future<void> openApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(database)],
        child: const KeepSubApp(),
      ),
    );
    await settle(tester);
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await settle(tester);
  }

  testWidgets(
    'empty state, validation, create, edit, notes, cancel and confirmed delete',
    (tester) async {
      await openApp(tester);
      expect(find.text('No subscriptions yet'), findsOneWidget);
      expect(
        tester
            .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
            .items
            .length,
        3,
      );
      await press(tester, find.text('Add subscription'));
      await press(tester, find.text('Save subscription'));
      expect(find.text('Enter a subscription name.'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'),
        'ChatGPT Plus',
      );
      await tester.enterText(find.widgetWithText(TextFormField, 'Price'), '-1');
      await press(tester, find.text('Save subscription'));
      expect(find.textContaining('Enter a price of 0 or more'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Price'),
        '700.25',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Note (optional)'),
        'Personal plan',
      );
      await press(tester, find.text('Save subscription'));
      expect(find.text('ChatGPT Plus'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      await press(tester, find.text('Notes'));
      expect(find.text('Personal plan'), findsOneWidget);
      await press(tester, find.text('Edit subscription'));
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'),
        'Updated plan',
      );
      await press(tester, find.text('Save changes'));
      expect(find.text('Updated plan'), findsOneWidget);
      await press(tester, find.text('Cancel subscription'));
      expect(find.byType(AlertDialog), findsOneWidget);
      await press(
        tester,
        find.widgetWithText(OutlinedButton, 'Cancel subscription').last,
      );
      expect(find.text('Cancelled'), findsOneWidget);
      await press(tester, find.text('Edit subscription'));
      await press(tester, find.text('Delete subscription'));
      await press(tester, find.text('Keep subscription'));
      expect(
        await tester.runAsync(() => SubscriptionRepository(database).getAll()),
        hasLength(1),
      );
      await press(tester, find.text('Delete subscription'));
      await press(
        tester,
        find.widgetWithText(OutlinedButton, 'Delete subscription').last,
      );
      expect(find.text('No subscriptions yet'), findsOneWidget);
      expect(
        await tester.runAsync(() => SubscriptionRepository(database).getAll()),
        isEmpty,
      );
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    },
  );

  testWidgets(
    'navigation, search, paused filter, and calendar date selection',
    (tester) async {
      final now = DateTime.now();
      await tester.runAsync(() async {
        final repo = SubscriptionRepository(database);
        for (final name in ['ChatGPT Plus', 'Netflix']) {
          final id = await repo.save(
            SubscriptionDraft(
              name: name,
              amountMinor: 70000,
              currencyCode: 'THB',
              billingCycle: BillingCycle.monthly,
              billingInterval: 1,
              nextPaymentDate: DateTime(now.year, now.month, now.day),
              category: 'AI',
            ),
          );
          if (name == 'Netflix') {
            await repo.setStatus(id, SubscriptionStatus.paused);
          }
        }
      });
      await openApp(tester);
      await press(
        tester,
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Subscriptions'),
        ),
      );
      expect(find.text('ChatGPT Plus'), findsOneWidget);
      expect(find.text('Netflix'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'chatgpt');
      await settle(tester);
      expect(find.text('Netflix'), findsNothing);
      await press(tester, find.byTooltip('Clear search'));
      await press(tester, find.widgetWithText(OutlinedButton, 'Paused'));
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('ChatGPT Plus'), findsNothing);
      await press(
        tester,
        find.descendant(
          of: find.byType(BottomNavigationBar),
          matching: find.text('Calendar'),
        ),
      );
      await tester.scrollUntilVisible(
        find.text('ChatGPT Plus'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('ChatGPT Plus'), findsOneWidget);
      expect(find.text('1 subscription'), findsOneWidget);
      final alternate = now.day == 1 ? 2 : 1;
      await press(tester, find.text('$alternate').first);
      expect(
        find.text('No subscription payments on this date.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    },
  );

  testWidgets('theme changes instantly and is saved locally', (tester) async {
    await openApp(tester);
    await press(tester, find.byTooltip('Settings'));
    await press(tester, find.text('System'));
    await press(tester, find.text('Rain Dark').last);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    final settings = await tester.runAsync(
      () => database.select(database.preferences).getSingle(),
    );
    expect(settings!.theme, 'rain-dark');
    await closeApp(tester);
    await openApp(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('all Catalog themes persist and legacy themes still load', (
    tester,
  ) async {
    for (final entry in {
      'rain-light': (ThemeMode.light, const Color(0xFFEAF4F8)),
      'rain-dark': (ThemeMode.dark, const Color(0xFF0B1218)),
      'nord-light': (ThemeMode.light, const Color(0xFFECEFF4)),
      'nord-dark': (ThemeMode.dark, const Color(0xFF2E3440)),
      'light': (ThemeMode.light, const Color(0xFFEAF4F8)),
      'dark': (ThemeMode.dark, const Color(0xFF0B1218)),
    }.entries) {
      await tester.runAsync(
        () => SettingsRepository(database).update(theme: entry.key),
      );
      await openApp(tester);
      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, entry.value.$1);
      final theme = entry.value.$1 == ThemeMode.dark
          ? app.darkTheme!
          : app.theme!;
      expect(theme.scaffoldBackgroundColor, entry.value.$2);
      await press(tester, find.byTooltip('Settings'));
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    }
    await expectLater(
      SettingsRepository(database).update(theme: 'unknown'),
      throwsArgumentError,
    );
  });

  testWidgets('privacy policy is available from settings', (tester) async {
    await openApp(tester);
    await press(tester, find.byTooltip('Settings'));
    await tester.drag(find.byType(ListView), const Offset(0, -100));
    await tester.pumpAndSettle();
    await press(tester, find.text('Privacy policy'));
    expect(find.text('KeepSub Privacy Policy'), findsOneWidget);
    expect(
      find.textContaining('does not collect, transmit, sell, or share'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await closeApp(tester);
  });

  testWidgets('every screen supports all four themes and large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final id = await tester.runAsync(
      () => SubscriptionRepository(database).save(
        SubscriptionDraft(
          name: 'A subscription with a long service name',
          amountMinor: 19900,
          currencyCode: 'THB',
          billingCycle: BillingCycle.monthly,
          billingInterval: 1,
          nextPaymentDate: DateTime.now(),
          category: 'Productivity',
          note: 'Plan details and account notes.',
        ),
      ),
    );
    for (final theme in [
      'rain-light',
      'rain-dark',
      'nord-light',
      'nord-dark',
    ]) {
      await tester.runAsync(
        () => SettingsRepository(database).update(theme: theme),
      );
      for (final size in [const Size(320, 640), const Size(1200, 800)]) {
        tester.view.physicalSize = size;
        await openApp(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(KeepSubApp)),
        );
        for (final route in [
          '/',
          '/calendar',
          '/subscriptions',
          '/subscriptions/$id',
          '/subscriptions/new',
          '/subscriptions/$id/edit',
          '/settings',
          '/privacy',
        ]) {
          container.read(routerProvider).go(route);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: '$theme $size $route');
        }
        await closeApp(tester);
      }
    }
  });

  testWidgets('small phone and tablet layouts tolerate large text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 640), const Size(1200, 800)]) {
      tester.view.physicalSize = size;
      await openApp(tester);
      expect(tester.takeException(), isNull);
      await press(
        tester,
        find.descendant(
          of: find.byType(
            size.width >= 1000 ? NavigationRail : BottomNavigationBar,
          ),
          matching: find.text('Calendar'),
        ),
      );
      expect(tester.takeException(), isNull);
      await press(
        tester,
        find.descendant(
          of: find.byType(
            size.width >= 1000 ? NavigationRail : BottomNavigationBar,
          ),
          matching: find.text('Subscriptions'),
        ),
      );
      expect(tester.takeException(), isNull);
      await press(tester, find.byTooltip('Add subscription'));
      expect(tester.takeException(), isNull);
      await closeApp(tester);
    }
  });
}
