import 'package:flutter/material.dart';

import '../../../../constants/app_strings.dart';
import '../../../../constants/assets.dart';
import '../../../../extensions/build_context_extension.dart';

/// Shared emerald-coastal design tokens inspired by the Quy Nhon/iGiaLai mockups.
class CitizenPalette {
  CitizenPalette._();

  static const Color primaryEmerald = Color(0xFF0E7C5B);
  static const Color primaryEmeraldDark = Color(0xFF095941);
  static const Color lightCanvas = Color(0xFFF3F6F4);
  static const Color darkCanvas = Color(0xFF101514);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color darkCard = Color(0xFF192220);

  static const Color pendingBg = Color(0xFFFFF4D6);
  static const Color pendingFg = Color(0xFF9A6700);
  static const Color progressBg = Color(0xFFFFEFE0);
  static const Color progressFg = Color(0xFFB45309);
  static const Color resolvedBg = Color(0xFFE6F4EE);
  static const Color resolvedFg = Color(0xFF0E7C5B);

  static Color canvas(BuildContext context) =>
      context.isDarkMode ? darkCanvas : lightCanvas;

  static Color card(BuildContext context) =>
      context.isDarkMode ? darkCard : lightCard;

  static Color border(BuildContext context) => context.isDarkMode
      ? Colors.white.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.06);
}

/// Scenic Quy Nhơn coastal hero header with frosted search bar, bell, and
/// quick-grid button backed by the bundled Quy Nhơn aerial image asset.
class QuyNhonHeroHeader extends StatelessWidget {
  const QuyNhonHeroHeader({
    super.key,
    required this.searchHint,
    this.subtitle,
    this.searchController,
    this.onSearchChanged,
    this.onNotificationTap,
    this.onGridTap,
    this.height = 248,
    this.compact = false,
  });

  final String searchHint;
  final String? subtitle;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onGridTap;
  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final totalHeight = compact ? height : height + topPadding;

    return Semantics(
      header: true,
      label: AppStrings.brandHeaderTitle,
      child: SizedBox(
        height: totalHeight,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              Assets.quyNhonHeroBg,
              fit: BoxFit.cover,
              alignment: compact
                  ? const Alignment(0, -0.08)
                  : const Alignment(0, -0.74),
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: context.isDarkMode
                        ? const [
                            Color(0xFF0F2F2E),
                            Color(0xFF0B463B),
                            Color(0xFF09362C),
                          ]
                        : const [
                            Color(0xFF5FA8B8),
                            Color(0xFF2B8A7E),
                            Color(0xFF0E6E52),
                          ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: context.isDarkMode
                      ? [
                          Colors.black.withValues(alpha: 0.34),
                          Colors.black.withValues(alpha: 0.24),
                          Colors.black.withValues(alpha: 0.48),
                        ]
                      : [
                          Colors.black.withValues(alpha: 0.12),
                          Colors.black.withValues(alpha: 0.04),
                          Colors.black.withValues(alpha: 0.22),
                        ],
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, compact ? 16 : topPadding + 12, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: searchController,
                          onChanged: onSearchChanged,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF1F2937),
                          ),
                          decoration: InputDecoration(
                            hintText: searchHint,
                            hintStyle: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF6B7280),
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: Color(0xFF4B5563),
                              size: 20,
                            ),
                            border: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconButton(
                      icon: Icons.notifications_none_rounded,
                      showDot: true,
                      tooltip: 'Thông báo',
                      onTap: onNotificationTap,
                    ),
                    const SizedBox(width: 8),
                    _HeaderIconButton(
                      icon: Icons.grid_view_rounded,
                      tooltip: 'Bản đồ nhanh',
                      onTap: onGridTap,
                    ),
                  ],
                ),
                if (compact) ...[
                  const Spacer(),
                  Text(
                    AppStrings.brandHeaderTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.0,
                      color: Colors.white,
                      shadows: [
                        Shadow(
                          color: Colors.black.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.94),
                        shadows: [
                          Shadow(
                            color: Colors.black.withValues(alpha: 0.28),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    this.showDot = false,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool showDot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, color: const Color(0xFF1F2937), size: 22),
                if (showDot)
                  Positioned(
                    top: 10,
                    right: 11,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE63946),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
