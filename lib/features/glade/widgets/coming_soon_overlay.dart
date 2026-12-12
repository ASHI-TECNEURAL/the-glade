import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../design_system/glade_controls.dart';
import '../../../design_system/glade_theme.dart';

/// Leaves footer navigation available while covering unfinished sections.
class ComingSoonOverlay extends StatelessWidget {
  const ComingSoonOverlay({
    super.key,
    required this.section,
    required this.bottomPadding,
    required this.onHome,
  });

  final String section;
  final double bottomPadding;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    final colors = GladeColors.of(context);
    final text = Theme.of(context).textTheme;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: ColoredBox(
          color: colors.forest.withValues(alpha: .55),
          child: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                GladeSpace.xl,
                GladeSpace.xl,
                GladeSpace.xl,
                bottomPadding,
              ),
              child: Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: GladePanel(
                      padding: const EdgeInsets.all(GladeSpace.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Column(
                              children: [
                                Text(
                                  section,
                                  style: text.titleMedium,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: GladeSpace.md),
                                Text(
                                  'Coming Soon',
                                  style: text.headlineMedium,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: GladeSpace.xl),
                          FilledButton(
                            onPressed: onHome,
                            child: const Text('Back to Home'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
