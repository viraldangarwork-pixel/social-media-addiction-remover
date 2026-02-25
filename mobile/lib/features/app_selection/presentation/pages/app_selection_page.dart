import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/entities/blocked_app_entity.dart';
import '../../../../theme/app_colors.dart';

/// App selection screen — shows all installed apps grouped by category.
/// User can multi-select apps to block and search by name.
class AppSelectionPage extends StatefulWidget {
  const AppSelectionPage({super.key});

  @override
  State<AppSelectionPage> createState() => _AppSelectionPageState();
}

class _AppSelectionPageState extends State<AppSelectionPage> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _selectedPackages = {};
  String _searchQuery = '';
  AppCategory? _selectedCategory;

  // Mock apps — in real app, loaded from AppSelectionBloc via platform channel
  final List<BlockedAppEntity> _installedApps = const [
    BlockedAppEntity(
      packageName: 'com.instagram.android',
      appName: 'Instagram',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.twitter.android',
      appName: 'Twitter / X',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.zhiliaoapp.musically',
      appName: 'TikTok',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.facebook.katana',
      appName: 'Facebook',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.snapchat.android',
      appName: 'Snapchat',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.reddit.frontpage',
      appName: 'Reddit',
      category: AppCategory.socialMedia,
    ),
    BlockedAppEntity(
      packageName: 'com.whatsapp',
      appName: 'WhatsApp',
      category: AppCategory.messaging,
    ),
    BlockedAppEntity(
      packageName: 'com.google.android.youtube',
      appName: 'YouTube',
      category: AppCategory.entertainment,
    ),
    BlockedAppEntity(
      packageName: 'com.netflix.mediaclient',
      appName: 'Netflix',
      category: AppCategory.entertainment,
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BlockedAppEntity> get _filteredApps {
    return _installedApps.where((app) {
      final matchesSearch = _searchQuery.isEmpty ||
          app.appName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          app.packageName.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesCategory =
          _selectedCategory == null || app.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();
  }

  Map<AppCategory, List<BlockedAppEntity>> get _groupedApps {
    final grouped = <AppCategory, List<BlockedAppEntity>>{};
    for (final app in _filteredApps) {
      grouped.putIfAbsent(app.category, () => []).add(app);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Block Apps'),
        actions: [
          if (_selectedPackages.isNotEmpty)
            TextButton(
              onPressed: _saveSelection,
              child: Text('Save (${_selectedPackages.length})'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search apps...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Category filter chips
          _CategoryFilterBar(
            selected: _selectedCategory,
            onSelected: (cat) =>
                setState(() => _selectedCategory = cat == _selectedCategory ? null : cat),
          ),

          // App list grouped by category
          Expanded(
            child: _filteredApps.isEmpty
                ? const Center(
                    child: Text('No apps found'),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 100),
                    itemCount: _buildListItems().length,
                    itemBuilder: (context, index) {
                      final item = _buildListItems()[index];
                      return item
                          .animate()
                          .fadeIn(delay: Duration(milliseconds: index * 30))
                          .slideX(begin: 0.1, end: 0);
                    },
                  ),
          ),
        ],
      ),

      // Save FAB
      floatingActionButton: _selectedPackages.isEmpty
          ? null
          : FloatingActionButton.extended(
              onPressed: _saveSelection,
              icon: const Icon(Icons.check_rounded),
              label: Text('Block ${_selectedPackages.length} App(s)'),
            ),
    );
  }

  List<Widget> _buildListItems() {
    final items = <Widget>[];
    final grouped = _groupedApps;

    for (final entry in grouped.entries) {
      // Category header
      items.add(_CategoryHeader(category: entry.key));

      // Apps in category
      for (final app in entry.value) {
        items.add(
          _AppListTile(
            app: app,
            isSelected: _selectedPackages.contains(app.packageName),
            onToggle: () => setState(() {
              if (_selectedPackages.contains(app.packageName)) {
                _selectedPackages.remove(app.packageName);
              } else {
                _selectedPackages.add(app.packageName);
              }
            }),
          ),
        );
      }
    }

    return items;
  }

  void _saveSelection() {
    // In real app: dispatch AppSelectionBloc event to save to local DB
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedPackages.length} app(s) will be blocked during focus hours'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ),
    );
    Navigator.of(context).pop();
  }
}

class _CategoryFilterBar extends StatelessWidget {
  final AppCategory? selected;
  final void Function(AppCategory) onSelected;

  const _CategoryFilterBar({required this.selected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        children: AppCategory.values.map((cat) {
          final isSelected = selected == cat;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FilterChip(
              label: Text(cat.displayName),
              selected: isSelected,
              onSelected: (_) => onSelected(cat),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  final AppCategory category;
  const _CategoryHeader({required this.category});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        category.displayName,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AppListTile extends StatelessWidget {
  final BlockedAppEntity app;
  final bool isSelected;
  final VoidCallback onToggle;

  const _AppListTile({
    required this.app,
    required this.isSelected,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Text(
          app.appName.substring(0, 1).toUpperCase(),
          style: TextStyle(color: Theme.of(context).colorScheme.primary),
        ),
      ),
      title: Text(app.appName),
      subtitle: Text(
        app.packageName,
        style: Theme.of(context).textTheme.bodySmall,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Checkbox(
        value: isSelected,
        onChanged: (_) => onToggle(),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      onTap: onToggle,
    );
  }
}
