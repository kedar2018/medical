import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/user.dart';
import '../providers/api_provider.dart';
import '../providers/session_provider.dart';
import '../widgets/app_scaffold.dart';

class UsersPage extends ConsumerStatefulWidget {
  const UsersPage({super.key});

  @override
  ConsumerState<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends ConsumerState<UsersPage> {
  String _roleFilter = 'all';
  Future<List<User>>? _usersFuture;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _usersFuture = _fetchUsers();
  }

  Future<List<User>> _fetchUsers() async {
    final api = ref.read(apiProvider);
    final query = <String, dynamic>{'select': '*'};
    if (_roleFilter != 'all') {
      query['role'] = 'eq.${_roleFilter}';
    }
    final data = await api.getList('/users', query: query);
    return data
        .map((item) => User.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).valueOrNull;
    final role = session?.role ?? '';

    return AppScaffold(
      title: 'Users',
      selectedIndex: navIndexForRoute('/users', role),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  DropdownButton<String>(
                    value: _roleFilter,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _roleFilter = value;
                        _usersFuture = _fetchUsers();
                      });
                    },
                    items: const [
                      DropdownMenuItem(value: 'all', child: Text('All roles')),
                      DropdownMenuItem(
                          value: 'wholesaler', child: Text('Wholesaler')),
                      DropdownMenuItem(
                          value: 'retailer', child: Text('Retailer')),
                      DropdownMenuItem(
                          value: 'delivery', child: Text('Delivery')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Users', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<User>>(
              future: _usersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Text('Error: ${snapshot.error}');
                }
                final users = snapshot.data ?? [];
                if (users.isEmpty) {
                  return const Center(child: Text('No users found.'));
                }
                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return Card(
                      child: ListTile(
                        title: Text(user.email),
                        subtitle: Text('Role: ${user.role}'),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
