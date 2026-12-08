import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Label on the left, right-aligned value on the right.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs + 2),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.tradeColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Align, not a bare Text: a loose Flexible would leave the value
          // starting mid-row instead of against the trailing edge.
          Flexible(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style:
                    (emphasize
                            ? context.textTheme.titleMedium
                            : context.textTheme.bodyMedium)
                        ?.copyWith(
                          color: valueColor,
                          fontWeight: emphasize
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
