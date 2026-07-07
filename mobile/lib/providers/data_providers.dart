import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/entitlements.dart';
import '../models/memory.dart';
import '../models/person.dart';
import '../models/session.dart';
import '../models/user_settings.dart';
import 'core_providers.dart';

/// People list (auto-refreshable via ref.invalidate).
final peopleProvider = FutureProvider<List<Person>>((ref) async {
  return ref.watch(peopleRepositoryProvider).list();
});

final personMemoriesProvider =
    FutureProvider.family<List<Memory>, String>((ref, personId) async {
  return ref.watch(peopleRepositoryProvider).memories(personId);
});

/// Session history list.
final historyProvider = FutureProvider<List<SessionSummary>>((ref) async {
  return ref.watch(sessionRepositoryProvider).list();
});

final sessionDetailProvider =
    FutureProvider.family<SessionDetail, String>((ref, id) async {
  return ref.watch(sessionRepositoryProvider).get(id);
});

/// Approved memories.
final memoriesProvider = FutureProvider<List<Memory>>((ref) async {
  return ref.watch(memoryRepositoryProvider).list();
});

final memoryUsageProvider =
    FutureProvider.family<List<MemoryUsage>, String>((ref, id) async {
  return ref.watch(memoryRepositoryProvider).usage(id);
});

final settingsProvider = FutureProvider<UserSettings>((ref) async {
  return ref.watch(userRepositoryProvider).getSettings();
});

final entitlementsProvider = FutureProvider<Entitlements>((ref) async {
  return ref.watch(userRepositoryProvider).getEntitlements();
});
