import 'package:flutter/material.dart';

/// 🎨 Modern Animated Sidebar Navigation
/// Features:
/// - Smooth hover animations
/// - Active state indicators
/// - Beautiful icons and gradients
/// - Responsive design
class ModernSidebar extends StatefulWidget {
  const ModernSidebar({super.key});

  @override
  State<ModernSidebar> createState() => _ModernSidebarState();
}

class _ModernSidebarState extends State<ModernSidebar>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late Animation<Offset> _slideAnimation;

  String _activeRoute = '/dashboard';
  int? _hoveredIndex;

  final List<SidebarItem> _menuItems = [
    SidebarItem(
      icon: Icons.dashboard_rounded,
      title: 'Dashboard',
      route: '/dashboard',
      gradient: const LinearGradient(
        colors: [Colors.blue, Colors.purple],
      ),
    ),
    SidebarItem(
      icon: Icons.directions_car_rounded,
      title: 'Drivers',
      route: '/drivers',
      gradient: const LinearGradient(
        colors: [Colors.green, Colors.teal],
      ),
    ),
    SidebarItem(
      icon: Icons.monitor_rounded,
      title: 'Ride Monitor',
      route: '/monitoring',
      gradient: const LinearGradient(
        colors: [Colors.orange, Colors.red],
      ),
    ),
    SidebarItem(
      icon: Icons.analytics_rounded,
      title: 'Analytics',
      route: '/analytics',
      gradient: const LinearGradient(
        colors: [Colors.purple, Colors.pink],
      ),
    ),
    SidebarItem(
      icon: Icons.people_rounded,
      title: 'Users',
      route: '/users',
      gradient: const LinearGradient(
        colors: [Colors.indigo, Colors.blue],
      ),
    ),
    SidebarItem(
      icon: Icons.settings_rounded,
      title: 'Settings',
      route: '/settings',
      gradient: const LinearGradient(
        colors: [Colors.grey, Colors.blueGrey],
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOut,
    ));

    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        width: 280,
        height: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(2, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(child: _buildNavigation()),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Logo
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.blue, Colors.purple],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.qr_code_scanner_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),

          const SizedBox(height: 16),

          // App Name
          Text(
            'QRide Admin',
            style: Theme
                .of(context)
                .textTheme
                .titleLarge
                ?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),

          const SizedBox(height: 4),

          Text(
            'Safety Dashboard',
            style: Theme
                .of(context)
                .textTheme
                .bodySmall
                ?.copyWith(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavigation() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _menuItems.length,
      itemBuilder: (context, index) {
        final item = _menuItems[index];
        final isActive = _activeRoute == item.route;
        final isHovered = _hoveredIndex == index;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(bottom: 8),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hoveredIndex = index),
            onExit: (_) => setState(() => _hoveredIndex = null),
            child: GestureDetector(
              onTap: () => _onNavigate(item.route),
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isActive
                      ? item.gradient.colors.first.withOpacity(0.1)
                      : isHovered
                      ? Colors.grey[100]
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: isActive
                      ? Border.all(
                    color: item.gradient.colors.first.withOpacity(0.3),
                    width: 1,
                  )
                      : null,
                ),
                child: Row(
                  children: [
                    // Icon
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: isActive || isHovered ? item.gradient : null,
                        color: isActive || isHovered
                            ? null
                            : Colors.grey[400],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        item.icon,
                        color: isActive || isHovered
                            ? Colors.white
                            : Colors.grey[600],
                        size: 20,
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Title
                    Expanded(
                      child: Text(
                        item.title,
                        style: Theme
                            .of(context)
                            .textTheme
                            .bodyMedium
                            ?.copyWith(
                          color: isActive
                              ? item.gradient.colors.first
                              : Colors.grey[700],
                          fontWeight: isActive ? FontWeight.w600 : FontWeight
                              .normal,
                        ),
                      ),
                    ),

                    // Active indicator
                    if (isActive)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: item.gradient.colors.first,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          // Status indicator
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'System Online',
                        style: Theme
                            .of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                          color: Colors.green[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'All services running',
                        style: Theme
                            .of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(
                          color: Colors.green[600],
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Version info
          Text(
            'Version 2.0.0',
            style: Theme
                .of(context)
                .textTheme
                .bodySmall
                ?.copyWith(
              color: Colors.grey[500],
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  void _onNavigate(String route) {
    setState(() {
      _activeRoute = route;
    });

    // Add your navigation logic here
    // For example: context.go(route);
  }
}

class SidebarItem {
  final IconData icon;
  final String title;
  final String route;
  final LinearGradient gradient;

  const SidebarItem({
    required this.icon,
    required this.title,
    required this.route,
    required this.gradient,
  });
}