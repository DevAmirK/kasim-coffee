import '../widgets/coffee_art.dart';
import '../theme/app_theme.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/settings_provider.dart';
import '../widgets/settings_vault.dart';

import '../models/user.dart';
import '../widgets/stamp_card.dart';
import 'photo_diary_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.user,
    required this.stamps,
    required this.favoritesCount,
    required this.ratingsGiven,
    required this.onHistory,
    required this.onReset,
    required this.onLogout,
  });
  final User user;
  final int stamps;
  final int favoritesCount;
  final int ratingsGiven;
  final VoidCallback onHistory;
  final Future<bool> Function() onReset;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final name = context.watch<SettingsProvider>().displayName;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first)
        .join()
        .toUpperCase();
    void openPage(bool notes) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text(notes ? 'My notes' : 'Settings')),
            body: CoffeeBackground(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SettingsVault(notesOnly: notes, settingsOnly: !notes),
                  if (!notes) ...[
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.restart_alt),
                        title: const Text('Reset rewards and activity'),
                        onTap: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Reset rewards and activity?'),
                              content: const Text(
                                'This clears your stamps, favorites and ratings. Your cart and account will be kept.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Reset'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true || !context.mounted) return;
                          if (!await onReset() || !context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Activity reset')),
                          );
                        },
                      ),
                    ),
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.logout),
                        title: Text(
                          'Log out',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                        onTap: onLogout,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.primary,
                foregroundColor: AppTheme.graphite,
                child: Text(initials),
              ),
              title: Text(
                name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${user.coffeeLevel}\n${user.email}'),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 6),
          StampCard(stamps: stamps),
          const SizedBox(height: 6),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('Order history'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: onHistory,
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.bookmark_border),
                  title: const Text('My notes'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPage(true),
                ),
                if (!kIsWeb &&
                    (defaultTargetPlatform == TargetPlatform.android ||
                        defaultTargetPlatform == TargetPlatform.iOS))
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const Text('Photo Diary'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PhotoDiaryScreen(email: user.email),
                      ),
                    ),
                  ),

                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.settings_outlined),
                  title: const Text('Settings'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openPage(false),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              '$favoritesCount favorites • $ratingsGiven ratings given',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
