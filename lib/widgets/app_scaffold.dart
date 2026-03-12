import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/session_provider.dart';
import 'ai_search_sheet.dart';

class NavItem {
  final String label;
  final IconData icon;
  final String route;
  final List<String> roles;

  const NavItem({
    required this.label,
    required this.icon,
    required this.route,
    required this.roles,
  });
}

const navItems = <NavItem>[
  NavItem(
    label: 'Dashboard',
    icon: Icons.dashboard_outlined,
    route: '/dashboard',
    roles: ['wholesaler', 'retailer'],
  ),
  NavItem(
    label: 'Products',
    icon: Icons.inventory_2_outlined,
    route: '/products',
    roles: ['wholesaler', 'retailer'],
  ),
  NavItem(
    label: 'Users',
    icon: Icons.verified_user_outlined,
    route: '/users',
    roles: ['wholesaler'],
  ),
  NavItem(
    label: 'Inventory',
    icon: Icons.warehouse_outlined,
    route: '/inventory',
    roles: ['wholesaler'],
  ),
  NavItem(
    label: 'Orders',
    icon: Icons.receipt_long_outlined,
    route: '/orders',
    roles: ['wholesaler', 'retailer', 'delivery'],
  ),
  NavItem(
    label: 'Create Order',
    icon: Icons.shopping_cart_outlined,
    route: '/cart',
    roles: ['retailer'],
  ),
];

List<NavItem> navItemsForRole(String role) {
  return navItems.where((item) => item.roles.contains(role)).toList();
}

int navIndexForRoute(String route, String role) {
  final available = navItemsForRole(role);
  final index = available.indexWhere((item) => route.startsWith(item.route));
  return index == -1 ? 0 : index;
}

class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.child,
    required this.selectedIndex,
  });

  final String title;
  final Widget child;
  final int selectedIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';
    final available = navItemsForRole(role);

    return LayoutBuilder(
      builder: (context, constraints) {
        final theme = Theme.of(context);
        final width = constraints.maxWidth;
        final isDesktop = width >= 1024;
        final isTablet = width >= 600 && width < 1024;
        final isMobile = width < 600;
        final extendRail = width >= 1280;

        Widget navigationRail() {
          return NavigationRail(
            selectedIndex: selectedIndex,
            extended: extendRail,
            labelType: extendRail
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.local_pharmacy_outlined,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                  if (!extendRail) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Med',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            onDestinationSelected: (index) {
              context.go(available[index].route);
            },
            destinations: [
              for (final item in available)
                NavigationRailDestination(
                  icon: Icon(item.icon),
                  label: Text(item.label),
                )
            ],
          );
        }

        NavigationBar? bottomNav() {
          if (!isMobile) return null;
          return NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) =>
                context.go(available[index].route),
            destinations: [
              for (final item in available)
                NavigationDestination(
                  icon: Icon(item.icon),
                  label: item.label,
                ),
            ],
          );
        }

        final content = Scaffold(
          appBar: AppBar(
            title: Text(title),
            actions: [
              IconButton(
                tooltip: 'AI Search',
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => const AISearchSheet(),
                  );
                },
                icon: const Icon(Icons.search_rounded),
              ),
              if (!isMobile)
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: TextButton.icon(
                    onPressed: () async {
                      await ref.read(sessionProvider.notifier).logout();
                      if (context.mounted) {
                        context.go('/login');
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ),
              if (isMobile)
                IconButton(
                  tooltip: 'Logout',
                  onPressed: () async {
                    await ref.read(sessionProvider.notifier).logout();
                    if (context.mounted) {
                      context.go('/login');
                    }
                  },
                  icon: const Icon(Icons.logout),
                ),
            ],
          ),
          body: SafeArea(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.surface,
                    theme.colorScheme.surfaceVariant.withOpacity(0.45),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: isDesktop ? 1280 : 1000,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 12 : 16),
                    child: child,
                  ),
                ),
              ),
            ),
          ),
          bottomNavigationBar: bottomNav(),
        );

        if (isTablet || isDesktop) {
          return Row(
            children: [
              navigationRail(),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ],
          );
        }

        return content;
      },
    );
  }
}
