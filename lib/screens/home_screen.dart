import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_item.dart';
import '../providers/auth_provider.dart';
import '../services/user_item_service.dart';
import '../widgets/user_items_tab.dart';
import 'profile_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.itemService});

  final UserItemService? itemService;

  Future<void> _openProfile(BuildContext context) => Navigator.of(context)
      .push<void>(MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    final theme = Theme.of(context);

    return DefaultTabController(
      length: UserItemCategory.values.length,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              CircleAvatar(
                backgroundImage: profile?.photoUrl == null
                    ? null
                    : NetworkImage(profile!.photoUrl!),
                child: profile?.photoUrl == null
                    ? const Icon(Icons.person_outline)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  profile?.name ?? 'Your profile',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'View or edit profile',
                onPressed: () => _openProfile(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Lost & Found'),
              Tab(text: 'Health'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            for (final category in UserItemCategory.values)
              UserItemsTab(category: category, service: itemService),
          ],
        ),
      ),
    );
  }
}