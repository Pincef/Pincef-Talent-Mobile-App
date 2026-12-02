import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talentbridge/features/auth/application/auth_provider.dart';
import '../data/team_repository.dart';

final teamRepositoryProvider = Provider((ref) => TeamRepository(ref.watch(dioProvider)));
final teamDataProvider = FutureProvider.autoDispose((ref) => ref.watch(teamRepositoryProvider).getTeam());
final companyAuditProvider = FutureProvider.autoDispose((ref) => ref.watch(teamRepositoryProvider).getAudit());
