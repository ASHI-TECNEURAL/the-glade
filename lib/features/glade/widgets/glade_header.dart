import 'package:flutter/material.dart';

import '../../../design_system/glade_controls.dart';
import '../../../design_system/glade_theme.dart';

class GladeHeader extends StatelessWidget {
  const GladeHeader({
    super.key,
    required this.onHome,
    required this.onSettings,
  });
  final VoidCallback onHome, onSettings;
  @override
  Widget build(BuildContext context) {
    final c = GladeColors.of(context);
    return Row(
      children: [
        Semantics(
          label: 'Kipp home',
          button: true,
          child: Tooltip(
            message: 'Kipp home',
            child: InkWell(
              onTap: onHome,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 100,
                height: 48,
                child: Image.asset(
                  'assets/glade/icons/kipp-logo-dark.webp',
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => Text(
                    'Kipp',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ),
            ),
          ),
        ),
        const Spacer(),
        DecoratedBox(
          decoration: BoxDecoration(
            color: c.forest.withValues(alpha: .88),
            shape: BoxShape.circle,
            border: Border.all(color: c.border),
          ),
          child: GladeIconButton(
            icon: Icons.tune,
            label: 'Experience settings',
            onPressed: onSettings,
          ),
        ),
      ],
    );
  }
}
