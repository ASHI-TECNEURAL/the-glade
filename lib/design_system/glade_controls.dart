import 'package:flutter/material.dart';

import 'glade_theme.dart';

class GladePanel extends StatelessWidget {
  const GladePanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final c = GladeColors.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.panel.withValues(alpha: .96),
        borderRadius: BorderRadius.circular(GladeSpace.cardRadius),
        border: Border.all(color: c.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x28000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class GladeIconButton extends StatelessWidget {
  const GladeIconButton({
    super.key,
    required this.icon,
    required this.label,
    this.onPressed,
    this.filled = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;
  @override
  Widget build(BuildContext context) {
    final c = GladeColors.of(context);
    return IconButton(
      tooltip: label,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: filled
          ? IconButton.styleFrom(
              backgroundColor: c.gold,
              foregroundColor: c.forest,
              disabledBackgroundColor: c.gold.withValues(alpha: .3),
              disabledForegroundColor: c.forest.withValues(alpha: .6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            )
          : null,
    );
  }
}

class SourceLabel extends StatelessWidget {
  const SourceLabel({super.key, required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 5,
        height: 5,
        decoration: BoxDecoration(
          color: GladeColors.of(context).sage,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: GladeSpace.sm),
      Expanded(
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    ],
  );
}
