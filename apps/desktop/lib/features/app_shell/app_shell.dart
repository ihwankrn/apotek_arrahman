import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/models/authenticated_user.dart';
import '../../core/routing/navigation_config.dart';
import '../../core/theme/app_theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    required this.path,
    required this.child,
    required this.user,
    required this.onLogout,
    super.key,
  });

  final String path;
  final Widget child;
  final AuthenticatedUser user;
  final Future<String?> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final activeEntry = flattenAppNavigation().firstWhere(
      (entry) => entry.path == path,
      orElse: () => dashboardNavigation,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 960;

        void navigate(String destination) {
          context.go(destination);
        }

        return Scaffold(
          drawer: compact
              ? Drawer(
                  width: 264,
                  child: SafeArea(
                    child: AppSidebar(
                      activePath: path,
                      onNavigate: (destination) {
                        Navigator.of(context).pop();
                        navigate(destination);
                      },
                    ),
                  ),
                )
              : null,
          body: Builder(
            builder: (scaffoldContext) {
              return Row(
                children: [
                  if (!compact)
                    SizedBox(
                      width: 256,
                      child: AppSidebar(
                        activePath: path,
                        onNavigate: navigate,
                      ),
                    ),
                  Expanded(
                    child: Column(
                      children: [
                        SafeArea(
                          bottom: false,
                          child: AppTopBar(
                            title: activeEntry.label,
                            showMenu: compact,
                            user: user,
                            onLogout: onLogout,
                            onMenuPressed: compact
                                ? () =>
                                    Scaffold.of(scaffoldContext).openDrawer()
                                : null,
                          ),
                        ),
                        Expanded(
                          child: SafeArea(
                            top: false,
                            child: ColoredBox(
                              color: AppColors.background,
                              child: child,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class AppSidebar extends StatelessWidget {
  const AppSidebar({
    required this.activePath,
    required this.onNavigate,
    super.key,
  });

  final String activePath;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDark,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 16, 22),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.local_pharmacy_rounded,
                    color: AppColors.accentLight,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Arrahmanfarma',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        'MANAJEMEN APOTEK',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 9,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              children: [
                for (final entry in appNavigationTree)
                  if (entry.isGroup)
                    _NavigationGroup(
                      entry: entry,
                      activePath: activePath,
                      onNavigate: onNavigate,
                    )
                  else
                    _NavigationTile(
                      entry: entry,
                      selected: entry.path == activePath,
                      onTap: () => onNavigate(entry.path!),
                    ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, height: 1),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: Colors.white12,
                  child: Icon(Icons.person_rounded,
                      color: Colors.white70, size: 19),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Administrator',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavigationGroup extends StatelessWidget {
  const _NavigationGroup({
    required this.entry,
    required this.activePath,
    required this.onNavigate,
  });

  final AppNavigationEntry entry;
  final String activePath;
  final ValueChanged<String> onNavigate;

  @override
  Widget build(BuildContext context) {
    final hasActiveChild =
        entry.children.any((child) => child.path == activePath);

    return Theme(
      data: Theme.of(context).copyWith(
        dividerColor: Colors.transparent,
        splashColor: Colors.white10,
        highlightColor: Colors.white10,
      ),
      child: ExpansionTile(
        key: ValueKey('${entry.label}-$hasActiveChild'),
        initiallyExpanded: hasActiveChild,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.only(left: 14, right: 4, bottom: 6),
        leading: Icon(
          entry.icon,
          color: hasActiveChild ? AppColors.accentLight : Colors.white70,
          size: 20,
        ),
        title: Text(
          entry.label,
          style: TextStyle(
            color: hasActiveChild ? Colors.white : Colors.white70,
            fontSize: 13,
            fontWeight: hasActiveChild ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        iconColor: Colors.white70,
        collapsedIconColor: Colors.white54,
        children: [
          for (final child in entry.children)
            _NavigationTile(
              entry: child,
              selected: child.path == activePath,
              onTap: () => onNavigate(child.path!),
            ),
        ],
      ),
    );
  }
}

class _NavigationTile extends StatelessWidget {
  const _NavigationTile({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final AppNavigationEntry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        key: ValueKey('nav-${entry.path}'),
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        selected: selected,
        selectedTileColor: AppColors.accent.withValues(alpha: 0.22),
        selectedColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        leading: Icon(
          entry.icon,
          size: 19,
          color: selected ? AppColors.accentLight : Colors.white60,
        ),
        title: Text(
          entry.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: selected ? Colors.white : Colors.white70,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

class AppTopBar extends StatelessWidget {
  const AppTopBar({
    required this.title,
    required this.showMenu,
    required this.user,
    required this.onLogout,
    this.onMenuPressed,
    super.key,
  });

  final String title;
  final bool showMenu;
  final AuthenticatedUser user;
  final Future<String?> Function() onLogout;
  final VoidCallback? onMenuPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 22),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5EAF0))),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Row(
            children: [
              if (showMenu) ...[
                IconButton(
                  tooltip: 'Buka navigasi',
                  onPressed: onMenuPressed,
                  icon: const Icon(Icons.menu_rounded),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                    ),
                    if (constraints.maxWidth >= 620)
                      const Text(
                        'Apotek  /  Operasional',
                        style: TextStyle(
                          color: AppColors.textHint,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              if (constraints.maxWidth >= 720)
                const _SearchVisual()
              else if (constraints.maxWidth >= 500)
                IconButton(
                  tooltip: 'Cari',
                  onPressed: () {},
                  icon: const Icon(Icons.search_rounded),
                ),
              const SizedBox(width: 8),
              Stack(
                children: [
                  IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  Positioned(
                    right: 9,
                    top: 9,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              if (constraints.maxWidth >= 620)
                _ProfileVisual(user: user, onLogout: onLogout)
              else
                _ProfileVisual(
                  user: user,
                  onLogout: onLogout,
                  compact: true,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SearchVisual extends StatelessWidget {
  const _SearchVisual();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 236,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFE5EAF0)),
      ),
      child: const Row(
        children: [
          Icon(Icons.search_rounded, size: 19, color: AppColors.textHint),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Cari menu atau data',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: AppColors.textHint, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileVisual extends StatelessWidget {
  const _ProfileVisual({
    required this.user,
    required this.onLogout,
    this.compact = false,
  });

  final AuthenticatedUser user;
  final Future<String?> Function() onLogout;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Profil pengguna',
      onSelected: (value) async {
        if (value != 'logout') return;
        final message = await onLogout();
        if (message != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem<String>(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                user.fullName,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${user.role} · ${user.username}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem<String>(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
              SizedBox(width: 10),
              Text('Keluar'),
            ],
          ),
        ),
      ],
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.surfaceVariant,
            child: Icon(
              Icons.person_rounded,
              size: 18,
              color: AppColors.primary,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 9),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 150),
              child: Text(
                user.fullName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          const SizedBox(width: 3),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: AppColors.textSecondary,
            size: 18,
          ),
        ],
      ),
    );
  }
}
