import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/subscriptions/presentation/subscriptions_screen.dart';
import '../features/subscriptions/presentation/subscription_form_screen.dart';
import '../features/subscriptions/presentation/subscription_detail_screen.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/settings/presentation/privacy_policy_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _NavigationShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/subscriptions',
                builder: (context, state) => const SubscriptionsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/subscriptions/new',
        builder: (context, state) => const SubscriptionFormScreen(),
      ),
      GoRoute(
        path: '/subscriptions/:id/edit',
        builder: (context, state) => SubscriptionFormScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? -1,
        ),
      ),
      GoRoute(
        path: '/subscriptions/:id',
        builder: (context, state) => SubscriptionDetailScreen(
          id: int.tryParse(state.pathParameters['id']!) ?? -1,
        ),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/privacy',
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _NavigationShell extends StatelessWidget {
  const _NavigationShell({required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Scaffold(
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  extended: true,
                  minExtendedWidth:
                      220 *
                      (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(
                        1,
                        1.6,
                      ),
                  selectedIndex: shell.currentIndex,
                  onDestinationSelected: shell.goBranch,
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.layers_outlined,
                            color: colors.onPrimary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'KeepSub',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  trailing: Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: TextButton.icon(
                      onPressed: () => context.push('/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Settings'),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.home_outlined),
                      label: Text('Home'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      label: Text('Calendar'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.view_list_outlined),
                      label: Text('Subscriptions'),
                    ),
                  ],
                ),
                VerticalDivider(width: 1, color: colors.outlineVariant),
                Expanded(child: shell),
              ],
            )
          : shell,
      bottomNavigationBar: wide
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Theme.of(context).colorScheme.outline),
                ),
              ),
              child: BottomNavigationBar(
                currentIndex: shell.currentIndex,
                onTap: (index) => shell.goBranch(index),
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.home_outlined),
                    activeIcon: Icon(Icons.home),
                    label: 'Home',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.calendar_month_outlined),
                    label: 'Calendar',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.view_list_outlined),
                    label: 'Subscriptions',
                  ),
                ],
              ),
            ),
    );
  }
}
