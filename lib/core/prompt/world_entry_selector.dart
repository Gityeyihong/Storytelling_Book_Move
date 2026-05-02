import 'dart:convert';
import 'package:huaben/core/database/tables.dart';
import 'package:huaben/core/database/database.dart';

class WorldEntrySelector {
  WorldEntrySelector();

  List<WorldEntry> selectEntries(
    List<WorldEntry> entries, {
    required String messageContent,
    required Map<String, String> sceneData,
  }) {
    final results = <WorldEntry>[];
    final seenIds = <int>{};

    for (final entry in entries) {
      if (!entry.active) continue;

      bool shouldInclude = false;

      switch (entry.triggerMode) {
        case 'always':
          shouldInclude = true;
          break;

        case 'keyword':
          shouldInclude = _evaluateKeyword(entry, messageContent);
          break;

        case 'scene':
          shouldInclude = _evaluateScene(entry, sceneData);
          break;
      }

      if (shouldInclude && !seenIds.contains(entry.id)) {
        results.add(entry);
        seenIds.add(entry.id);
      }
    }

    return results;
  }

  bool _evaluateKeyword(WorldEntry entry, String messageContent) {
    if (entry.condition == null || messageContent.isEmpty) return false;
    try {
      final condition = jsonDecode(entry.condition!) as Map<String, dynamic>;
      final keywords = (condition['keywords'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [];
      for (final keyword in keywords) {
        if (messageContent.contains(keyword)) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  bool _evaluateScene(WorldEntry entry, Map<String, String> sceneData) {
    if (entry.condition == null) return false;
    try {
      final condition = jsonDecode(entry.condition!) as Map<String, dynamic>;
      for (final key in condition.keys) {
        final expected = condition[key]?.toString() ?? '';
        final actual = sceneData[key] ?? '';
        if (expected != actual) {
          return false;
        }
      }
      return condition.isNotEmpty;
    } catch (_) {}
    return false;
  }
}
