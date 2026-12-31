import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talentbridge/core/network/dio_provider.dart';
import '../data/admin_repository.dart';
import '../data/models/admin_models.dart';

typedef AdminJobsQuery = ({int page, String search});
typedef AdminTicketsQuery = ({int page, String status});
typedef AdminUsersQuery = ({int page, String search});

final adminRepositoryProvider =
    Provider((ref) => AdminRepository(ref.watch(dioProvider)));

final adminOverviewProvider = FutureProvider.autoDispose<AdminOverviewMetrics>(
  (ref) => ref.watch(adminRepositoryProvider).getOverview(),
);

final adminTrackingProvider = FutureProvider.autoDispose
    .family<AdminTrackingSummary, int>(
  (ref, days) => ref.watch(adminRepositoryProvider).getTrackingSummary(days: days),
);

final adminBillingHealthProvider =
    FutureProvider.autoDispose<AdminBillingHealth>(
  (ref) => ref.watch(adminRepositoryProvider).getBillingHealth(),
);

final adminAiUsageProvider =
    FutureProvider.autoDispose.family<AdminAiUsageSummary, int>(
  (ref, days) => ref.watch(adminRepositoryProvider).getAiUsage(days: days),
);

final adminUsersProvider = FutureProvider.autoDispose
    .family<AdminPaginatedResult<AdminUserRecord>, AdminUsersQuery>(
  (ref, query) => ref.watch(adminRepositoryProvider).listUsers(
        page: query.page,
        search: query.search,
      ),
);

final adminCompanyLinkedInStatusProvider =
    FutureProvider.autoDispose<AdminLinkedInStatus>(
  (ref) => ref.watch(adminRepositoryProvider).getCompanyLinkedInStatus(),
);

final adminSubscriptionsProvider =
    FutureProvider.autoDispose<List<AdminSubscriptionRecord>>(
  (ref) => ref.watch(adminRepositoryProvider).listSubscriptions(),
);

final adminJobsProvider = FutureProvider.autoDispose
    .family<AdminPaginatedResult<AdminJobRecord>, AdminJobsQuery>(
  (ref, query) => ref.watch(adminRepositoryProvider).listJobs(
        page: query.page,
        search: query.search,
      ),
);

final adminExternalJobsProvider = FutureProvider.autoDispose
    .family<AdminPaginatedResult<AdminJobRecord>, AdminJobsQuery>(
  (ref, query) => ref.watch(adminRepositoryProvider).listExternalJobs(
        page: query.page,
        search: query.search,
      ),
);

final adminTicketsProvider = FutureProvider.autoDispose
    .family<AdminPaginatedResult<AdminTicketRecord>, AdminTicketsQuery>(
  (ref, query) => ref.watch(adminRepositoryProvider).listTickets(
        page: query.page,
        status: query.status,
      ),
);
