import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';

/// `data` object of GET /health (API.md §6).
final healthProvider = FutureProvider.autoDispose<Map<String, dynamic>>((
  ref,
) async {
  final res = await ref
      .watch(dioProvider)
      .get<Map<String, dynamic>>('/health');
  return res.data!['data'] as Map<String, dynamic>;
});
