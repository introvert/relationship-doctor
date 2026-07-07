import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/token_store.dart';
import '../data/auth_repository.dart';
import '../data/memory_repository.dart';
import '../data/output_repository.dart';
import '../data/people_repository.dart';
import '../data/session_repository.dart';
import '../data/user_repository.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(tokenStore: ref.watch(tokenStoreProvider)),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(
    api: ref.watch(apiClientProvider),
    tokenStore: ref.watch(tokenStoreProvider),
  ),
);

final userRepositoryProvider =
    Provider<UserRepository>((ref) => UserRepository(ref.watch(apiClientProvider)));

final peopleRepositoryProvider = Provider<PeopleRepository>(
    (ref) => PeopleRepository(ref.watch(apiClientProvider)));

final sessionRepositoryProvider = Provider<SessionRepository>(
    (ref) => SessionRepository(ref.watch(apiClientProvider)));

final outputRepositoryProvider = Provider<OutputRepository>(
    (ref) => OutputRepository(ref.watch(apiClientProvider)));

final memoryRepositoryProvider = Provider<MemoryRepository>(
    (ref) => MemoryRepository(ref.watch(apiClientProvider)));
