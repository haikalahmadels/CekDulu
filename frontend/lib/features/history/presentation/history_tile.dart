import 'package:flutter/material.dart';

import '../../../core/storage/app_database.dart';
import '../../../core/ui/format.dart';
import '../../../core/ui/risk_widgets.dart';
import '../../../domain/entities/verdict.dart';

const historyLevelNames = {
  RiskLevel.danger: 'Bahaya',
  RiskLevel.caution: 'Waspada',
  RiskLevel.safe: 'Aman',
};

/// One past check, shared by Beranda and Riwayat: level icon, the subject on
/// one line, "Waspada · 4 Des, 10.12" under it.
class HistoryTile extends StatelessWidget {
  const HistoryTile(
    this.row, {
    super.key,
    required this.onTap,
    this.onLongPress,
  });

  final HistoryRow row;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final level = RiskLevel.values.byName(row.level);
    return ListTile(
      leading: RiskIcon(level),
      title: Text(
        shortenMiddle(row.title),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        '${historyLevelNames[level]} · ${formatShortDateTime(DateTime.fromMillisecondsSinceEpoch(row.createdAt, isUtc: true))}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
