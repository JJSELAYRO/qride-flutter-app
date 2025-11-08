import 'package:flutter/material.dart';
import '../../theme/qride_theme.dart';

/// 🧭 Community-Friendly Navigation Bar
/// Designed for all age groups with larger touch targets and clear labeling
class CommunityBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<CommunityNavItem> items;
  final Color? backgroundColor;
  final Color? selectedColor;
  final Color? unselectedColor;
  final double height;

  const CommunityBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.backgroundColor,
    this.selectedColor,
    this.unselectedColor,
    this.height = 80,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveSelectedColor = selectedColor ?? theme.colorScheme.primary;
    final effectiveUnselectedColor = unselectedColor ??
        theme.colorScheme.onSurfaceVariant;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: items
              .asMap()
              .entries
              .map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isSelected = currentIndex == index;

            return Expanded(
              child: _buildNavItem(
                context,
                item,
                isSelected,
                effectiveSelectedColor,
                effectiveUnselectedColor,
                    () => onTap(index),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildNavItem(BuildContext context,
      CommunityNavItem item,
      bool isSelected,
      Color selectedColor,
      Color unselectedColor,
      VoidCallback onTap,) {
    final theme = Theme.of(context);

    return Semantics(
      label: '${item.label} ${isSelected ? 'selected' : ''} tab',
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Badge container for icon
              Container(
                width: 56,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected
                      ? selectedColor.withOpacity(0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        isSelected ? item.selectedIcon : item.icon,
                        color: isSelected ? selectedColor : unselectedColor,
                        size: 26, // Larger icons for better visibility
                      ),
                    ),
                    if (item.badgeCount != null && item.badgeCount! > 0)
                      Positioned(
                        top: 4,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: QRideColors.error,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 18,
                            minHeight: 18,
                          ),
                          child: Text(
                            item.badgeCount! > 99 ? '99+' : '${item
                                .badgeCount}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              // Label with larger text
              Text(
                item.label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isSelected ? selectedColor : unselectedColor,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 12, // Larger font for better readability
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CommunityNavItem {
  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final int? badgeCount;

  const CommunityNavItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    this.badgeCount,
  });
}

/// 🧭 Community App Bar - Enhanced for better usability
class CommunityAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool centerTitle;
  final double elevation;
  final VoidCallback? onBack;
  final bool automaticallyImplyLeading;

  const CommunityAppBar({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.backgroundColor,
    this.foregroundColor,
    this.centerTitle = true,
    this.elevation = 0,
    this.onBack,
    this.automaticallyImplyLeading = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();

    return AppBar(
      title: Column(
        children: [
          Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w600,
              fontSize: 20, // Larger title for better readability
              color: foregroundColor ?? theme.colorScheme.onSurface,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: (foregroundColor ?? theme.colorScheme.onSurface)
                    .withOpacity(0.7),
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
      leading: leading ?? (automaticallyImplyLeading && canPop
          ? CommunityIconButton(
        icon: Icons.arrow_back_ios_rounded,
        onPressed: onBack ?? () => Navigator.of(context).pop(),
        tooltip: 'Go back',
        size: CommunityIconSize.large,
      )
          : null),
      actions: actions?.map((action) {
        if (action is IconButton) {
          // Wrap regular IconButton with community-friendly version
          return CommunityIconButton(
            icon: action.icon as IconData,
            onPressed: action.onPressed,
            tooltip: action.tooltip,
            size: CommunityIconSize.large,
          );
        }
        return action;
      }).toList(),
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      foregroundColor: foregroundColor ?? theme.colorScheme.onSurface,
      centerTitle: centerTitle,
      elevation: elevation,
      scrolledUnderElevation: elevation,
      toolbarHeight: subtitle != null ? 72 : 64, // Taller for subtitle
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(subtitle != null ? 72 : 64);
}

/// 🧭 Community Icon Button - Larger touch targets for all ages
class CommunityIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final Color? backgroundColor;
  final CommunityIconSize size;
  final int? badgeCount;
  final bool isSelected;

  const CommunityIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
    this.color,
    this.backgroundColor,
    this.size = CommunityIconSize.medium,
    this.badgeCount,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonSize = _getButtonSize();
    final iconSize = _getIconSize();

    Widget button = Container(
      width: buttonSize,
      height: buttonSize,
      decoration: BoxDecoration(
        color: isSelected
            ? (backgroundColor ?? theme.colorScheme.primary).withOpacity(0.15)
            : backgroundColor,
        borderRadius: BorderRadius.circular(buttonSize / 2),
        border: isSelected
            ? Border.all(
          color: theme.colorScheme.primary.withOpacity(0.3),
          width: 1,
        )
            : null,
      ),
      child: Stack(
        children: [
          Center(
            child: IconButton(
              icon: Icon(
                icon,
                size: iconSize,
                color: color ?? theme.colorScheme.onSurface,
              ),
              onPressed: onPressed,
              tooltip: tooltip,
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(
                minWidth: buttonSize,
                minHeight: buttonSize,
              ),
            ),
          ),
          if (badgeCount != null && badgeCount! > 0)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: QRideColors.error,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 18,
                  minHeight: 18,
                ),
                child: Text(
                  badgeCount! > 99 ? '99+' : '$badgeCount',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ],
      ),
    );

    if (tooltip != null) {
      button = Semantics(
        label: tooltip,
        button: true,
        enabled: onPressed != null,
        child: button,
      );
    }

    return button;
  }

  double _getButtonSize() {
    switch (size) {
      case CommunityIconSize.small:
        return 40;
      case CommunityIconSize.medium:
        return 48;
      case CommunityIconSize.large:
        return 56;
      case CommunityIconSize.extraLarge:
        return 64;
    }
  }

  double _getIconSize() {
    switch (size) {
      case CommunityIconSize.small:
        return 20;
      case CommunityIconSize.medium:
        return 24;
      case CommunityIconSize.large:
        return 28;
      case CommunityIconSize.extraLarge:
        return 32;
    }
  }
}

enum CommunityIconSize {
  small,
  medium,
  large,
  extraLarge,
}

/// 🧭 Community Tab Bar - Enhanced for better accessibility
class CommunityTabBar extends StatelessWidget implements PreferredSizeWidget {
  final List<CommunityTab> tabs;
  final TabController? controller;
  final ValueChanged<int>? onTap;
  final Color? selectedColor;
  final Color? unselectedColor;
  final Color? backgroundColor;
  final double height;

  const CommunityTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.onTap,
    this.selectedColor,
    this.unselectedColor,
    this.backgroundColor,
    this.height = 60,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveSelectedColor = selectedColor ?? theme.colorScheme.primary;
    final effectiveUnselectedColor = unselectedColor ??
        theme.colorScheme.onSurfaceVariant;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: TabBar(
        controller: controller,
        onTap: onTap,
        tabs: tabs.map((tab) => _buildTab(context, tab, theme)).toList(),
        labelColor: effectiveSelectedColor,
        unselectedLabelColor: effectiveUnselectedColor,
        indicatorColor: effectiveSelectedColor,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab,
        labelStyle: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 14, // Larger text for better readability
        ),
        unselectedLabelStyle: theme.textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w500,
          fontSize: 14,
        ),
        isScrollable: tabs.length > 3,
        tabAlignment: tabs.length > 3 ? TabAlignment.start : TabAlignment.fill,
      ),
    );
  }

  Widget _buildTab(BuildContext context, CommunityTab tab, ThemeData theme) {
    return Tab(
      height: height - 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tab.icon != null) ...[
              Stack(
                children: [
                  Icon(
                    tab.icon,
                    size: 22, // Larger icons
                  ),
                  if (tab.badgeCount != null && tab.badgeCount! > 0)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: QRideColors.error,
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          tab.badgeCount! > 9 ? '9+' : '${tab.badgeCount}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                tab.text,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height);
}

class CommunityTab {
  final String text;
  final IconData? icon;
  final int? badgeCount;

  const CommunityTab({
    required this.text,
    this.icon,
    this.badgeCount,
  });
}

/// 🧭 Community Drawer - Enhanced sidebar navigation
class CommunityDrawer extends StatelessWidget {
  final String? userDisplayName;
  final String? userEmail;
  final Widget? userAvatar;
  final List<CommunityDrawerItem> items;
  final Color? backgroundColor;
  final Color? headerColor;

  const CommunityDrawer({
    super.key,
    this.userDisplayName,
    this.userEmail,
    this.userAvatar,
    required this.items,
    this.backgroundColor,
    this.headerColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      backgroundColor: backgroundColor ?? theme.colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Enhanced header
            if (userDisplayName != null || userEmail != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: QRideColors.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (userAvatar != null) ...[
                      userAvatar!,
                      const SizedBox(height: 16),
                    ],
                    if (userDisplayName != null) ...[
                      Text(
                        userDisplayName!,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    if (userEmail != null) ...[
                      Text(
                        userEmail!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Menu items
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return _buildDrawerItem(context, item, theme);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, CommunityDrawerItem item,
      ThemeData theme) {
    if (item.isDivider) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Divider(
          color: theme.colorScheme.outline.withOpacity(0.2),
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: (item.isSelected ?? false)
                ? theme.colorScheme.primary.withOpacity(0.15)
                : theme.colorScheme.surfaceVariant.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            item.icon,
            color: (item.isSelected ?? false)
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
            size: 22,
          ),
        ),
        title: Text(
          item.title,
          style: theme.textTheme.bodyLarge?.copyWith(
            fontWeight: (item.isSelected ?? false)
                ? FontWeight.w600
                : FontWeight.w500,
            color: (item.isSelected ?? false)
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurface,
          ),
        ),
        subtitle: item.subtitle != null
            ? Text(
          item.subtitle!,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        )
            : null,
        trailing: item.trailing,
        onTap: item.onTap,
        selected: item.isSelected ?? false,
        selectedTileColor: theme.colorScheme.primary.withOpacity(0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        minVerticalPadding: 12,
      ),
    );
  }
}

class CommunityDrawerItem {
  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool? isSelected;
  final bool isDivider;

  const CommunityDrawerItem({
    this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.isSelected,
  }) : isDivider = false;

  const CommunityDrawerItem.divider()
      : icon = null,
        title = '',
        subtitle = null,
        trailing = null,
        onTap = null,
        isSelected = null,
        isDivider = true;
}