import 'package:material_ui/material_ui.dart' hide Text;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'app_card.dart';
import 'icon_action_button.dart';
import 'status_badge.dart';
import 'app_text.dart';
import '../../core/localization/translator.dart';

class AppTableColumn {
  const AppTableColumn({required this.label, this.flex = 1});

  final String label;
  final int flex;
}

class AppTableAction {
  const AppTableAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final Color? color;
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
}

class AppTableRowData {
  const AppTableRowData({
    required this.cells,
    this.status,
    this.statusTone = StatusBadgeTone.neutral,
    this.actions = const [],
  });

  final List<String> cells;
  final String? status;
  final StatusBadgeTone statusTone;
  final List<AppTableAction> actions;
}

class AppDataTable extends StatelessWidget {
  const AppDataTable({
    super.key,
    required this.columns,
    required this.itemCount,
    required this.rowBuilder,
    this.title,
    this.trailing,
    this.controller,
    this.shrinkWrap = false,
    this.actionsWidth = 140,
  });

  final List<AppTableColumn> columns;
  final int itemCount;
  final AppTableRowData Function(int index) rowBuilder;
  final String? title;
  final Widget? trailing;
  final ScrollController? controller;
  final bool shrinkWrap;
  final double actionsWidth;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
        children: [
          if (title != null || trailing != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.cardPadding,
                AppSpacing.cardPadding,
                AppSpacing.cardPadding,
                AppSpacing.lg,
              ),
              child: Row(
                children: [
                  if (title != null)
                    Expanded(
                      child: Text(
                        title!,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ?trailing,
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.cardPadding,
              vertical: AppSpacing.md,
            ),
            color: AppColors.surface,
            child: Row(
              children: [
                ...columns.map(
                  (column) => Expanded(
                    flex: column.flex,
                    child: Text(
                      tr(column.label).toUpperCase(),
                      style: AppTypography.tableHeader,
                    ),
                  ),
                ),
                SizedBox(width: actionsWidth),
              ],
            ),
          ),
          const Divider(height: 1),
          if (shrinkWrap)
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: itemCount,
              itemBuilder: (_, index) => _row(index),
            )
          else
            Expanded(
              child: Scrollbar(
                controller: controller,
                thumbVisibility: controller != null,
                child: ListView.builder(
                  controller: controller,
                  itemCount: itemCount,
                  itemBuilder: (_, index) => _row(index),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(int index) {
    final row = rowBuilder(index);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.cardPadding,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              ...List.generate(columns.length, (cellIndex) {
                final value = cellIndex < row.cells.length
                    ? row.cells[cellIndex]
                    : '';
                return Expanded(
                  flex: columns[cellIndex].flex,
                  child: Text(
                    value,
                    style: AppTypography.tableCell,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }),
              SizedBox(
                width: actionsWidth,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (row.status != null)
                      StatusBadge(label: row.status!, tone: row.statusTone),
                    ...row.actions.map(
                      (action) => Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: IconActionButton(
                          icon: action.icon,
                          tooltip: action.tooltip,
                          onPressed: action.onPressed,
                          color: action.color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (index != itemCount - 1) const Divider(height: 1),
      ],
    );
  }
}
