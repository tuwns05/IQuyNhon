import 'package:flutter/material.dart';

import '../../../../theme/app_theme.dart';

/// Modern Professional Dashboard design tokens strictly scoped to the
/// Dispatcher role. Blue & white primary palette with dark-mode support.
class DispatcherPalette {
  DispatcherPalette._();

  // Brand Blues
  static const primaryBlue = Color(0xFF1D4ED8);
  static const primaryBlueHover = Color(0xFF1E40AF);
  static const accentBlue = Color(0xFF2563EB);
  static const skyBlue = Color(0xFF0284C7);
  static const indigo = Color(0xFF4F46E5);

  // Semantic Colors
  static const success = Color(0xFF059669);
  static const warning = Color(0xFFD97706);
  static const danger = Color(0xFFDC2626);

  // Light Neutrals
  static const lightCanvas = Color(0xFFF4F7FB);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceAlt = Color(0xFFF8FAFC);
  static const lightBorder = Color(0xFFE2E8F0);
  static const lightTextPrimary = Color(0xFF0F172A);
  static const lightTextSecondary = Color(0xFF64748B);
  static const lightBlueTint = Color(0xFFEFF6FF);

  // Dark Neutrals
  static const darkCanvas = Color(0xFF0B1120);
  static const darkSurface = Color(0xFF111827);
  static const darkSurfaceAlt = Color(0xFF1E293B);
  static const darkBorder = Color(0xFF1F2937);
  static const darkTextPrimary = Color(0xFFF8FAFC);
  static const darkTextSecondary = Color(0xFF94A3B8);
  static const darkBlueTint = Color(0xFF172554);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color canvas(BuildContext context) =>
      isDark(context) ? darkCanvas : lightCanvas;

  static Color surface(BuildContext context) =>
      isDark(context) ? darkSurface : lightSurface;

  static Color surfaceAlt(BuildContext context) =>
      isDark(context) ? darkSurfaceAlt : lightSurfaceAlt;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static Color blueTint(BuildContext context) =>
      isDark(context) ? darkBlueTint : lightBlueTint;

  static Color tint(BuildContext context, Color color) =>
      color.withValues(alpha: isDark(context) ? 0.18 : 0.10);

  static List<BoxShadow> cardShadow(BuildContext context,
      {bool hovered = false}) {
    if (isDark(context)) {
      return const [];
    }
    return [
      BoxShadow(
        color: const Color(0xFF0F172A)
            .withValues(alpha: hovered ? 0.08 : 0.04),
        blurRadius: hovered ? 18 : 10,
        offset: Offset(0, hovered ? 6 : 2),
      ),
    ];
  }

  /// Scoped ThemeData applied exclusively inside `DispatcherShellScreen`.
  static ThemeData scopedTheme(BuildContext context) {
    final base = Theme.of(context);
    final dark = base.brightness == Brightness.dark;
    final surfaceColor = dark ? darkSurface : lightSurface;
    final canvasColor = dark ? darkCanvas : lightCanvas;
    final borderColor = dark ? darkBorder : lightBorder;
    final primaryText = dark ? darkTextPrimary : lightTextPrimary;
    final secondaryText = dark ? darkTextSecondary : lightTextSecondary;

    final scheme = (dark
            ? ColorScheme.dark(
                primary: const Color(0xFF60A5FA),
                onPrimary: const Color(0xFF0F172A),
                secondary: const Color(0xFF38BDF8),
                surface: surfaceColor,
                onSurface: primaryText,
                outline: borderColor,
                error: const Color(0xFFF87171),
              )
            : ColorScheme.light(
                primary: primaryBlue,
                onPrimary: Colors.white,
                secondary: accentBlue,
                surface: surfaceColor,
                onSurface: primaryText,
                outline: borderColor,
                error: danger,
              ))
        .copyWith(surfaceContainerLowest: surfaceColor);

    return base.copyWith(
      colorScheme: scheme,
      scaffoldBackgroundColor: canvasColor,
      dividerColor: borderColor,
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: AppTheme.title14,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryText,
          side: BorderSide(color: borderColor),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: AppTheme.subtitle14,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? darkSurfaceAlt : Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: AppTheme.body14.copyWith(color: secondaryText),
        labelStyle: AppTheme.body14.copyWith(color: secondaryText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: primaryBlue, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: borderColor),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStatePropertyAll(
          dark ? darkSurfaceAlt : const Color(0xFFF1F5F9),
        ),
        headingTextStyle: AppTheme.title12.copyWith(
          color: secondaryText,
          letterSpacing: 0.2,
        ),
        dataTextStyle: AppTheme.body14.copyWith(color: primaryText),
        dividerThickness: 1,
        horizontalMargin: 16,
        columnSpacing: 20,
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: borderColor),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : secondaryText,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? primaryBlue
              : (dark ? darkSurfaceAlt : const Color(0xFFE2E8F0)),
        ),
      ),
    );
  }
}

/// Reusable dashboard surface card with crisp border, subtle shadow, and
/// smooth hover feedback on web/desktop.
class DispatcherCard extends StatefulWidget {
  const DispatcherCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = EdgeInsets.zero,
    this.borderColor,
    this.onTap,
    this.borderRadius = 14,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  State<DispatcherCard> createState() => _DispatcherCardState();
}

class _DispatcherCardState extends State<DispatcherCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final defaultBorder = DispatcherPalette.border(context);
    final effectiveBorder = _hovered && widget.onTap != null
        ? DispatcherPalette.accentBlue.withValues(alpha: 0.5)
        : (widget.borderColor ?? defaultBorder);

    return Container(
      margin: widget.margin,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: widget.onTap != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: DispatcherPalette.surface(context),
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: effectiveBorder),
            boxShadow: DispatcherPalette.cardShadow(
              context,
              hovered: _hovered && widget.onTap != null,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: Padding(
                padding: widget.padding,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Crisp status/category pill badge with optional leading dot or icon.
class DispatcherStatusBadge extends StatelessWidget {
  const DispatcherStatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.showDot = false,
    this.icon,
    this.filled = false,
  });

  final String label;
  final Color color;
  final bool showDot;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? color : DispatcherPalette.tint(context, color);
    final fg = filled ? Colors.white : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: filled
            ? null
            : Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ] else if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppTheme.title12.copyWith(color: fg, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}

/// Consistent empty & error state views for dispatcher screens.
class DispatcherEmptyView extends StatelessWidget {
  const DispatcherEmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 64),
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: DispatcherPalette.blueTint(context),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 32,
              color: DispatcherPalette.primaryBlue,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: AppTheme.title16.copyWith(
            color: DispatcherPalette.textPrimary(context),
          ),
          textAlign: TextAlign.center,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            style: AppTheme.body14.copyWith(
              color: DispatcherPalette.textSecondary(context),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}

class DispatcherErrorView extends StatelessWidget {
  const DispatcherErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.retryLabel,
  });

  final String message;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 64),
        Center(
          child: Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: DispatcherPalette.tint(context, DispatcherPalette.danger),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.error_outline_rounded,
              size: 32,
              color: DispatcherPalette.danger,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          message,
          style: AppTheme.body14.copyWith(
            color: DispatcherPalette.textSecondary(context),
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(retryLabel),
          ),
        ),
      ],
    );
  }
}

/// Small segmented tab bar pill selector matching modern dashboard aesthetics.
class DispatcherSegmentedTabs extends StatelessWidget {
  const DispatcherSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.counts,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final List<int>? counts;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DispatcherPalette.isDark(context)
            ? DispatcherPalette.darkSurfaceAlt
            : const Color(0xFFE2E8F0).withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            _SegmentedItem(
              label: labels[i],
              count: counts != null && i < counts!.length ? counts![i] : null,
              selected: i == selectedIndex,
              onTap: () => onChanged(i),
            ),
          ],
        ],
      ),
    );
  }
}

class _SegmentedItem extends StatelessWidget {
  const _SegmentedItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeBg = DispatcherPalette.surface(context);
    final activeText = DispatcherPalette.primaryBlue;
    final inactiveText = DispatcherPalette.textSecondary(context);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? activeBg : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
            boxShadow: selected ? DispatcherPalette.cardShadow(context) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTheme.title14.copyWith(
                  color: selected ? activeText : inactiveText,
                  fontSize: 13.5,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: selected
                        ? DispatcherPalette.primaryBlue
                        : DispatcherPalette.border(context),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: AppTheme.title10.copyWith(
                      color: selected
                          ? Colors.white
                          : DispatcherPalette.textSecondary(context),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Modal header used across bottom sheets for a consistent look.
class DispatcherModalHeader extends StatelessWidget {
  const DispatcherModalHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor = DispatcherPalette.primaryBlue,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: DispatcherPalette.tint(context, iconColor),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTheme.title18.copyWith(
                  color: DispatcherPalette.textPrimary(context),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppTheme.body12.copyWith(
                    color: DispatcherPalette.textSecondary(context),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.close_rounded,
            color: DispatcherPalette.textSecondary(context),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}
