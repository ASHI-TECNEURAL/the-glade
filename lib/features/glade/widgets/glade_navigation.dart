import 'package:flutter/material.dart';

import '../../../design_system/glade_controls.dart';
import '../../../design_system/glade_theme.dart';

class GladeNavigation extends StatelessWidget {
  const GladeNavigation({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final int selected;
  final ValueChanged<int> onSelect;
  static const labels = [
    'Home',
    'Arrivals',
    'Connections',
    'Activities',
    'Studio',
  ];
  static const icons = [
    Icons.home_outlined,
    Icons.inbox_outlined,
    Icons.people_outline,
    Icons.auto_awesome_outlined,
    Icons.dashboard_outlined,
  ];
  @override
  Widget build(BuildContext context) {
    final c = GladeColors.of(context);
    return GladePanel(
      padding: const EdgeInsets.all(5),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == selected,
                button: true,
                label: labels[i],
                child: Tooltip(
                  message: labels[i],
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      borderRadius: BorderRadius.circular(14),
                      focusColor: c.gold.withValues(alpha: .25),
                      child: Ink(
                        decoration: BoxDecoration(
                          color: i == selected
                              ? c.sage.withValues(alpha: .12)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 2,
                        ),
                        child: ExcludeSemantics(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icons[i],
                                size: 21,
                                color: i == selected ? c.gold : c.muted,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelSmall!
                                    .copyWith(
                                      fontSize: 9,
                                      color: i == selected ? c.gold : c.muted,
                                    ),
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
        ],
      ),
    );
  }
}
