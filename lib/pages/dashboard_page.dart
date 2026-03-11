import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/session.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final _adTitleController = TextEditingController();
  final _adImageUrlController = TextEditingController();
  final _adLinkController = TextEditingController();

  int? _adId;
  bool _loadingAd = false;
  bool _savingAd = false;
  bool _retailerPopupHandled = false;
  String? _initRole;

  @override
  void dispose() {
    _adTitleController.dispose();
    _adImageUrlController.dispose();
    _adLinkController.dispose();
    super.dispose();
  }

  Future<void> _loadWholesalerAd() async {
    final session = ref.read(sessionProvider).valueOrNull;
    if (session == null) return;

    setState(() => _loadingAd = true);
    try {
      final api = ref.read(apiProvider);
      final data = await api.getList('/advertisements', query: {
        'wholesaler_id': 'eq.${session.userId}',
        'order': 'updated_at.desc',
        'limit': '1',
      });
      if (data.isNotEmpty) {
        final ad = data.first as Map<String, dynamic>;
        _adId = ad['id'] as int?;
        _adTitleController.text = ad['title'] as String? ?? '';
        _adImageUrlController.text = ad['image_url'] as String? ?? '';
        _adLinkController.text = ad['link_url'] as String? ?? '';
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to load advertisement config.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loadingAd = false);
      }
    }
  }

  Future<void> _saveWholesalerAd() async {
    final imageUrl = _adImageUrlController.text.trim();
    if (imageUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Image URL is required.')),
      );
      return;
    }

    final session = ref.read(sessionProvider).valueOrNull;
    if (session == null) return;

    setState(() => _savingAd = true);
    try {
      final api = ref.read(apiProvider);
      final payload = <String, dynamic>{
        'wholesaler_id': session.userId,
        'title': _adTitleController.text.trim().isEmpty
            ? 'Advertisement'
            : _adTitleController.text.trim(),
        'image_url': imageUrl,
        'link_url': _adLinkController.text.trim().isEmpty
            ? null
            : _adLinkController.text.trim(),
        'active': true,
      };
      if (_adId == null) {
        final created = await api.postJson('/advertisements', payload);
        _adId = created['id'] as int?;
      } else {
        await api.patchJson('/advertisements', payload, query: {'id': 'eq.$_adId'});
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Advertisement saved.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save advertisement: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _savingAd = false);
      }
    }
  }

  Future<void> _showRetailerAdvertisementPopup() async {
    if (_retailerPopupHandled || !mounted) return;
    _retailerPopupHandled = true;
    try {
      final api = ref.read(apiProvider);
      final data = await api.getList('/advertisements', query: {
        'active': 'eq.true',
        'order': 'updated_at.desc',
        'limit': '1',
      });
      if (!mounted || data.isEmpty) return;

      final ad = data.first as Map<String, dynamic>;
      final title = (ad['title'] as String?)?.trim();
      final imageUrl = (ad['image_url'] as String?)?.trim();
      if (imageUrl == null || imageUrl.isEmpty) return;

      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (context) {
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title?.isNotEmpty == true ? title! : 'Advertisement',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, __) {
                            return const ColoredBox(
                              color: Color(0x11000000),
                              child: Center(
                                child: Text('Unable to load ad image'),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    } catch (_) {
      // Keep this silent for retailers if ads table is missing/unavailable.
    }
  }

  void _ensureRoleInit(String role) {
    if (_initRole == role) return;
    _initRole = role;
    if (role == 'wholesaler') {
      _retailerPopupHandled = false;
      _loadWholesalerAd();
      return;
    }
    if (role == 'retailer') {
      _retailerPopupHandled = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showRetailerAdvertisementPopup();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';
    final title =
        role == 'wholesaler' ? 'Wholesaler Dashboard' : 'Retailer Dashboard';
    _ensureRoleInit(role);

    return AppScaffold(
      title: title,
      selectedIndex: navIndexForRoute('/dashboard', role),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final isMobile = width < 600;
          final isDesktop = width >= 1100;
          final cardWidth = isMobile
              ? width
              : isDesktop
                  ? 300.0
                  : 240.0;

          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: isMobile ? 80 : 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 20),
                    child: isMobile
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _HeroBadge(role: role),
                              const SizedBox(height: 12),
                              _HeroText(session: session, role: role),
                            ],
                          )
                        : Row(
                            children: [
                              _HeroBadge(role: role),
                              const SizedBox(width: 16),
                              _HeroText(session: session, role: role),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 16,
                  runSpacing: 16,
                  children: [
                    _DashboardCard(
                      width: cardWidth,
                      title: 'Products',
                      subtitle: 'Browse and manage catalog',
                      icon: Icons.inventory_2_outlined,
                    ),
                    if (role == 'wholesaler')
                      _DashboardCard(
                        width: cardWidth,
                        title: 'Inventory',
                        subtitle: 'Track stock and expiry',
                        icon: Icons.warehouse_outlined,
                      ),
                    if (role == 'retailer')
                      _DashboardCard(
                        width: cardWidth,
                        title: 'Create Order',
                        subtitle: 'Build and send new order',
                        icon: Icons.shopping_cart_outlined,
                      ),
                    _DashboardCard(
                      width: cardWidth,
                      title: 'Orders',
                      subtitle: 'Check order status',
                      icon: Icons.receipt_long_outlined,
                    ),
                  ],
                ),
                if (role == 'wholesaler') ...[
                  const SizedBox(height: 20),
                  Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: isDesktop ? 900 : width,
                      ),
                      child: Card(
                        child: Padding(
                          padding: EdgeInsets.all(isMobile ? 14 : 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Retailer Popup Advertisement',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add one image URL. Retailers will see it in a dismissible popup after login.',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                              const SizedBox(height: 16),
                              TextField(
                                controller: _adTitleController,
                                decoration: const InputDecoration(
                                  labelText: 'Title (optional)',
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _adImageUrlController,
                                decoration: const InputDecoration(
                                  labelText: 'Image URL',
                                  hintText: 'https://example.com/banner.jpg',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _adLinkController,
                                decoration: const InputDecoration(
                                  labelText: 'Link URL (optional)',
                                  hintText: 'https://example.com',
                                ),
                              ),
                              if (_adImageUrlController.text.trim().isNotEmpty) ...[
                                const SizedBox(height: 12),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: AspectRatio(
                                    aspectRatio: 16 / 9,
                                    child: Image.network(
                                      _adImageUrlController.text.trim(),
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, _, __) {
                                        return const ColoredBox(
                                          color: Color(0x11000000),
                                          child: Center(
                                            child: Text('Invalid image URL'),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ],
                              if (_loadingAd) ...[
                                const SizedBox(height: 12),
                                const LinearProgressIndicator(),
                              ],
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  FilledButton(
                                    onPressed: (_loadingAd || _savingAd)
                                        ? null
                                        : _saveWholesalerAd,
                                    child: _savingAd
                                        ? const SizedBox(
                                            height: 18,
                                            width: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Text('Save Advertisement'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.role});

  final String role;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(
        role == 'wholesaler'
            ? Icons.local_shipping_outlined
            : Icons.local_hospital_outlined,
        color: colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _HeroText extends StatelessWidget {
  const _HeroText({required this.session, required this.role});

  final UserSession? session;
  final String role;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome back, ${session?.name ?? ''}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          session?.shopName.isNotEmpty == true
              ? 'Shop: ${session?.shopName}'
              : 'Role: ${role.toUpperCase()}',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.width,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final double width;
  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
