import 'package:dio/dio.dart';
import 'models/admin_models.dart';

class AdminUserRecord {
  const AdminUserRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.company,
    this.profilePercent,
    this.missingProfileFields = const [],
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String status;
  final String? company;
  final int? profilePercent;
  final List<String> missingProfileFields;

  bool get isSuspended =>
      status.toLowerCase() == 'suspended' || status.toLowerCase() == 'inactive';

  AdminUserRecord copyWith({String? status}) => AdminUserRecord(
        id: id,
        name: name,
        email: email,
        role: role,
        status: status ?? this.status,
        company: company,
      profilePercent: profilePercent,
      missingProfileFields: missingProfileFields,
      );

  factory AdminUserRecord.fromJson(Map<String, dynamic> json) {
    final first = (json['firstName'] ?? '').toString().trim();
    final last = (json['lastName'] ?? '').toString().trim();
    final name = (json['name'] ?? '$first $last').toString().trim();
    return AdminUserRecord(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: name.isEmpty ? 'Unnamed user' : name,
      email: (json['email'] ?? '').toString(),
      role: (json['role'] ?? 'User').toString(),
      status: (json['status'] ??
              (json['isSuspended'] == true ? 'suspended' : 'active'))
          .toString(),
      company: (json['companyName'] ??
              (json['companyId'] is Map ? json['companyId']['name'] : null) ??
              (json['company'] is Map ? json['company']['name'] : null))
          ?.toString(),
      profilePercent: json['profileCompletion'] is Map
          ? _number(json['profileCompletion']['percent'])
          : null,
      missingProfileFields: json['profileCompletion'] is Map &&
              json['profileCompletion']['missing'] is List
          ? (json['profileCompletion']['missing'] as List)
              .map((value) => value.toString())
              .toList(growable: false)
          : const [],
    );
  }
}

class AdminSubscriptionRecord {
  const AdminSubscriptionRecord({
    required this.id,
    required this.accountName,
    required this.email,
    required this.plan,
    required this.status,
    this.renewsAt,
    this.provider,
    this.subscriberType,
    this.cancelAtPeriodEnd = false,
  });

  final String id;
  final String accountName;
  final String email;
  final String plan;
  final String status;
  final String? renewsAt;
  final String? provider;
  final String? subscriberType;
  final bool cancelAtPeriodEnd;

  factory AdminSubscriptionRecord.fromJson(Map<String, dynamic> json) {
    return AdminSubscriptionRecord(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      accountName: (json['accountName'] ?? 'Account').toString(),
      email: (json['email'] ?? '').toString(),
      plan: (json['planName'] ??
              (json['plan'] is Map ? json['plan']['name'] : json['plan']) ??
              'Unknown plan')
          .toString(),
      status: (json['status'] ?? 'unknown').toString(),
      renewsAt: (json['nextBillingAt'] ??
              json['currentPeriodEnd'] ??
              json['renewsAt'] ??
              json['renewalDate'])
          ?.toString(),
      provider: json['provider']?.toString(),
      subscriberType: json['subscriberType']?.toString(),
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] == true,
    );
  }
}

class AdminOverviewMetrics {
  const AdminOverviewMetrics({
    required this.users,
    required this.recruiters,
    required this.candidates,
    required this.companies,
    required this.jobs,
    required this.activeJobs,
    required this.applications,
    required this.activeSubscriptions,
    required this.pastDueSubscriptions,
    required this.upcomingRenewals,
    required this.plans,
    required this.webhookEvents,
    required this.registrationsTotal,
    required this.registrationsThisWeek,
    required this.registrationsLastWeek,
    required this.weeklyRegistrations,
  });
  final int users, recruiters, candidates, companies, jobs, activeJobs;
  final int applications, activeSubscriptions, pastDueSubscriptions;
  final int upcomingRenewals, plans, webhookEvents;
  final int registrationsTotal, registrationsThisWeek, registrationsLastWeek;
  final List<AdminWeeklyRegistration> weeklyRegistrations;

  factory AdminOverviewMetrics.fromJson(Map<String, dynamic> json) =>
      AdminOverviewMetrics(
        users: _number(json['users']),
        recruiters: _number(json['recruiters']),
        candidates: _number(json['candidates']),
        companies: _number(json['companies']),
        jobs: _number(json['jobs']),
        activeJobs: _number(json['activeJobs']),
        applications: _number(json['applications']),
        activeSubscriptions: _number(json['activeSubscriptions']),
        pastDueSubscriptions: _number(json['pastDueSubscriptions']),
        upcomingRenewals: _number(json['upcomingRenewals']),
        plans: _number(json['plans']),
        webhookEvents: _number(json['webhookEvents']),
        registrationsTotal: _number(_adminMap(json['registrations'])['total']),
        registrationsThisWeek: _number(_adminMap(json['registrations'])['thisWeek']),
        registrationsLastWeek: _number(_adminMap(json['registrations'])['lastWeek']),
        weeklyRegistrations: _adminList(_adminMap(json['registrations'])['weekly'])
            .map(AdminWeeklyRegistration.fromJson)
            .toList(growable: false),
      );
}

class AdminTrackingSummary {
  const AdminTrackingSummary({required this.data});
  final Map<String, dynamic> data;
  int get registrations => _number(data['registrations']);
  int get profilesStarted => _number(data['profilesStarted']);
  int get profilesComplete => _number(data['profilesComplete']);
  int get profilesIncomplete => _number(data['profilesIncomplete']);
  int get profilesNotStarted => _number(data['profilesNotStarted']);
  int get averageProfileCompletion => _number(data['averageProfileCompletion']);
  int get trackedEvents => _number(data['trackedEvents']);
  int get activeUsers => _number(data['activeUsers']);
  int get registeredInPeriod => _number(data['registeredInPeriod']);
  int get emailVerifiedInPeriod => _number(data['emailVerifiedInPeriod']);
  int get loginsInPeriod => _number(data['loginsInPeriod']);
  int get profilesCompletedInPeriod => _number(data['profilesCompletedInPeriod']);
  int get jobRecommendationsShown => _number(data['jobRecommendationsShown']);
  int get jobRecommendationsOpened => _number(data['jobRecommendationsOpened']);
  int get applicationsSubmitted => _number(data['applicationsSubmitted']);
  List<Map<String, dynamic>> get byCategory => _adminList(data['byCategory']);
  List<Map<String, dynamic>> get recent => _adminList(data['recent']);
  List<Map<String, dynamic>> get byDay => _adminList(data['byDay']);
  List<Map<String, dynamic>> get incompleteReasons =>
      _adminList(data['incompleteReasons']);
}

class AdminWeeklyRegistration {
  const AdminWeeklyRegistration({
    required this.weekStart,
    required this.candidates,
    required this.recruiters,
  });

  final DateTime weekStart;
  final int candidates;
  final int recruiters;
  int get total => candidates + recruiters;

  factory AdminWeeklyRegistration.fromJson(Map<String, dynamic> json) =>
      AdminWeeklyRegistration(
        weekStart: DateTime.tryParse((json['weekStart'] ?? '').toString()) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        candidates: _number(json['candidates']),
        recruiters: _number(json['recruiters']),
      );
}

Map<String, dynamic> _adminMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

List<Map<String, dynamic>> _adminList(dynamic value) => value is List
    ? value.whereType<Map>().map(Map<String, dynamic>.from).toList()
    : const [];

int _number(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

class AdminAiUsageSummary {
  const AdminAiUsageSummary({
    required this.days,
    required this.totals,
    required this.byDay,
    required this.byOperation,
    required this.byModel,
    required this.byKeySlot,
    required this.recent,
  });
  final int days;
  final Map<String, dynamic> totals;
  final List<Map<String, dynamic>> byDay,
      byOperation,
      byModel,
      byKeySlot,
      recent;

  factory AdminAiUsageSummary.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(String key) =>
        (json[key] as List? ?? const [])
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList(growable: false);
    return AdminAiUsageSummary(
      days: _number(json['days']),
      totals: Map<String, dynamic>.from(json['totals'] as Map? ?? const {}),
      byDay: rows('byDay'),
      byOperation: rows('byOperation'),
      byModel: rows('byModel'),
      byKeySlot: rows('byKeySlot'),
      recent: rows('recent'),
    );
  }
}

class AdminBillingHealth {
  const AdminBillingHealth(
      {required this.active,
      required this.pastDue,
      required this.cancelled,
      required this.renewalsNext30Days,
      required this.processedWebhooks,
      required this.planCount});
  final int active,
      pastDue,
      cancelled,
      renewalsNext30Days,
      processedWebhooks,
      planCount;
  factory AdminBillingHealth.fromJson(Map<String, dynamic> json) {
    final subscriptions =
        Map<String, dynamic>.from(json['subscriptions'] as Map? ?? const {});
    final webhooks =
        Map<String, dynamic>.from(json['webhooks'] as Map? ?? const {});
    return AdminBillingHealth(
      active: _number(subscriptions['active']),
      pastDue: _number(subscriptions['pastDue']),
      cancelled: _number(subscriptions['cancelled']),
      renewalsNext30Days: _number(subscriptions['renewalsNext30Days']),
      processedWebhooks: _number(webhooks['processed']),
      planCount: (json['plans'] as List? ?? const []).length,
    );
  }
}

/// Admin endpoints are isolated here so their paths and response mappings
/// can be aligned quickly once the backend contract is available.
class AdminRepository {
  AdminRepository(this._dio, {this.useDemoData = false});

  final Dio _dio;
  final bool useDemoData;

  final List<AdminUserRecord> _demoUsers = _seedUsers();
  final List<AdminSubscriptionRecord> _demoSubscriptions = _seedSubscriptions();
  final List<AdminJobRecord> _demoJobs = _seedJobs();
  final List<AdminTicketRecord> _demoTickets = _seedTickets();

  Future<AdminPaginatedResult<AdminUserRecord>> listUsers({
    int page = 1,
    int limit = 10,
    String search = '',
  }) async {
    if (useDemoData) {
      final query = search.trim().toLowerCase();
      final filtered = _demoUsers.where((user) {
        return query.isEmpty ||
            user.name.toLowerCase().contains(query) ||
            user.email.toLowerCase().contains(query) ||
            user.role.toLowerCase().contains(query);
      }).toList();
      return _paginate(filtered, page, limit);
    }
    final data =
        await _request(() => _dio.get('/admin/users', queryParameters: {
              'page': page,
              'limit': limit,
              if (search.trim().isNotEmpty) 'search': search.trim(),
            }));
    return AdminPaginatedResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminUserRecord.fromJson,
      'users',
    );
  }

  Future<void> setUserSuspended(String userId, bool suspended) async {
    if (useDemoData) {
      final index = _demoUsers.indexWhere((user) => user.id == userId);
      if (index >= 0) {
        _demoUsers[index] = _demoUsers[index].copyWith(
          status: suspended ? 'suspended' : 'active',
        );
      }
      return;
    }
    await _request(() => _dio.patch('/admin/users/$userId/status', data: {
          'status': suspended ? 'suspended' : 'active',
        }));
  }

  Future<AdminLinkedInStatus> getCompanyLinkedInStatus() async {
    final data = await _request(() => _dio.get('/admin/linkedin/status'));
    return AdminLinkedInStatus.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Uri> getCompanyLinkedInAuthorizationUrl() async {
    final data = await _request(() => _dio.post('/admin/linkedin/connect-url'));
    final url =
        Uri.tryParse((data as Map)['authorizationUrl']?.toString() ?? '');
    if (url == null ||
        url.scheme != 'https' ||
        url.host != 'www.linkedin.com') {
      throw Exception('LinkedIn returned an invalid authorization URL.');
    }
    return url;
  }

  Future<void> publishJobToCompanyLinkedIn(String jobId,
      {bool confirmRetry = false}) async {
    await _request(() => _dio.post('/admin/linkedin/jobs/$jobId/publish',
        data: {'confirmRetry': confirmRetry}));
  }

  Future<List<AdminSubscriptionRecord>> listSubscriptions() async {
    if (useDemoData) return List.unmodifiable(_demoSubscriptions);
    final data = await _request(() => _dio.get('/admin/subscriptions',
        queryParameters: {'page': 1, 'limit': 100}));
    final rows = _listFrom(data, const ['subscriptions', 'items']);
    return rows.map(AdminSubscriptionRecord.fromJson).toList(growable: false);
  }

  Future<AdminOverviewMetrics> getOverview() async {
    if (useDemoData) {
      return AdminOverviewMetrics(
          users: _demoUsers.length,
          recruiters: 4,
          candidates: 4,
          companies: 5,
          jobs: _demoJobs.length,
          activeJobs: 10,
          applications: 75,
          activeSubscriptions: 3,
          pastDueSubscriptions: 1,
          upcomingRenewals: 2,
          plans: 4,
          webhookEvents: 16,
          registrationsTotal: _demoUsers.length,
          registrationsThisWeek: 3,
          registrationsLastWeek: 2,
          weeklyRegistrations: List.generate(
            12,
            (index) => AdminWeeklyRegistration(
              weekStart: DateTime.now().subtract(Duration(days: (11 - index) * 7)),
              candidates: index % 4 + 1,
              recruiters: index % 3,
            ),
          ));
    }
    final data = await _request(() => _dio.get('/admin/overview'));
    return AdminOverviewMetrics.fromJson(
        Map<String, dynamic>.from(data as Map));
  }

  Future<AdminTrackingSummary> getTrackingSummary({int days = 30}) async {
    final data = await _request(() => _dio.get('/admin/tracking',
        queryParameters: {'days': days}));
    return AdminTrackingSummary(data: Map<String, dynamic>.from(data as Map));
  }

  Future<AdminBillingHealth> getBillingHealth() async {
    final data = await _request(() => _dio.get('/admin/billing-health'));
    return AdminBillingHealth.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<AdminAiUsageSummary> getAiUsage({int days = 30}) async {
    final data = await _request(
        () => _dio.get('/admin/ai-usage', queryParameters: {'days': days}));
    return AdminAiUsageSummary.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Paginated platform job listing. Demo data is enabled until the admin
  /// endpoint is available; set [useDemoData] to false to call the API.
  Future<AdminPaginatedResult<AdminJobRecord>> listJobs({
    int page = 1,
    int limit = 8,
    String search = '',
  }) async {
    if (useDemoData) {
      final query = search.trim().toLowerCase();
      final filtered = _demoJobs.where((job) {
        return query.isEmpty ||
            job.title.toLowerCase().contains(query) ||
            job.companyName.toLowerCase().contains(query) ||
            job.location.toLowerCase().contains(query);
      }).toList();
      return _paginate(filtered, page, limit);
    }
    final data = await _request(() => _dio.get('/admin/jobs', queryParameters: {
          'page': page,
          'limit': limit,
          if (search.trim().isNotEmpty) 'search': search.trim(),
        }));
    return AdminPaginatedResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminJobRecord.fromJson,
      'jobs',
    );
  }

  Future<AdminPaginatedResult<AdminJobRecord>> listExternalJobs({
    int page = 1, int limit = 8, String search = '',
  }) async {
    final data = await _request(() => _dio.get('/admin/external-jobs', queryParameters: {
      'page': page, 'limit': limit, if (search.trim().isNotEmpty) 'search': search.trim(),
    }));
    return AdminPaginatedResult.fromJson(
      Map<String, dynamic>.from(data as Map), AdminJobRecord.fromJson, 'externalJobs');
  }

  Future<void> createExternalJob(Map<String, dynamic> payload) async {
    await _request(() => _dio.post('/admin/external-jobs', data: payload));
  }

  Future<void> updateExternalJob(String id, Map<String, dynamic> payload) async {
    await _request(() => _dio.patch('/admin/external-jobs/$id', data: payload));
  }

  Future<void> deleteExternalJob(String id) async {
    await _request(() => _dio.delete('/admin/external-jobs/$id'));
  }

  Future<AdminPaginatedResult<AdminTicketRecord>> listTickets({
    int page = 1,
    int limit = 8,
    String status = 'all',
  }) async {
    if (useDemoData) {
      final filtered = status == 'all'
          ? _demoTickets
          : _demoTickets.where((ticket) => ticket.status == status).toList();
      return _paginate(filtered, page, limit);
    }
    final data =
        await _request(() => _dio.get('/admin/tickets', queryParameters: {
              'page': page,
              'limit': limit,
              if (status != 'all') 'status': status,
            }));
    return AdminPaginatedResult.fromJson(
      Map<String, dynamic>.from(data as Map),
      AdminTicketRecord.fromJson,
      'tickets',
    );
  }

  Future<void> updateTicketStatus(String ticketId, String status) async {
    if (useDemoData) {
      final index = _demoTickets.indexWhere((ticket) => ticket.id == ticketId);
      if (index >= 0) {
        _demoTickets[index] = _demoTickets[index].copyWith(status: status);
      }
      return;
    }
    await _request(() => _dio
        .patch('/admin/tickets/$ticketId/status', data: {'status': status}));
  }

  Future<void> addTicketReply(String ticketId, String body) async {
    if (useDemoData) {
      final index = _demoTickets.indexWhere((ticket) => ticket.id == ticketId);
      if (index >= 0) {
        final ticket = _demoTickets[index];
        _demoTickets[index] = ticket.copyWith(
          replies: [
            ...ticket.replies,
            AdminTicketReply(
              author: 'TalentBridge Support',
              body: body,
              createdAt: DateTime.now(),
            ),
          ],
        );
      }
      return;
    }
    await _request(() =>
        _dio.post('/admin/tickets/$ticketId/replies', data: {'body': body}));
  }

  AdminPaginatedResult<T> _paginate<T>(
      List<T> source, int requestedPage, int limit) {
    final safeLimit = limit < 1 ? 1 : limit;
    final totalPages = source.isEmpty ? 1 : (source.length / safeLimit).ceil();
    final page = requestedPage.clamp(1, totalPages).toInt();
    final start = (page - 1) * safeLimit;
    final end = (start + safeLimit).clamp(0, source.length).toInt();
    return AdminPaginatedResult<T>(
      items: source.sublist(start, end),
      total: source.length,
      page: page,
      limit: safeLimit,
      totalPages: totalPages,
    );
  }

  static List<AdminUserRecord> _seedUsers() => const [
        AdminUserRecord(
            id: 'u-3001',
            name: 'Dare Omotayo',
            email: 'dare@example.com',
            role: 'Recruiter',
            status: 'active',
            company: 'Northstar Labs'),
        AdminUserRecord(
            id: 'u-3002',
            name: 'Mariam Bello',
            email: 'mariam@example.com',
            role: 'Recruiter',
            status: 'active',
            company: 'Mosaic Health'),
        AdminUserRecord(
            id: 'u-3003',
            name: 'Chidi Eze',
            email: 'chidi@example.com',
            role: 'Candidate',
            status: 'active'),
        AdminUserRecord(
            id: 'u-3004',
            name: 'Tola Akin',
            email: 'tola@example.com',
            role: 'Candidate',
            status: 'suspended'),
        AdminUserRecord(
            id: 'u-3005',
            name: 'Samuel Okafor',
            email: 'samuel@example.com',
            role: 'Recruiter',
            status: 'active',
            company: 'Tandem Works'),
        AdminUserRecord(
            id: 'u-3006',
            name: 'Aisha Yusuf',
            email: 'aisha@example.com',
            role: 'Candidate',
            status: 'active'),
        AdminUserRecord(
            id: 'u-3007',
            name: 'Emeka Nwosu',
            email: 'emeka@example.com',
            role: 'Recruiter',
            status: 'active',
            company: 'Coastline'),
        AdminUserRecord(
            id: 'u-3008',
            name: 'Grace Obi',
            email: 'grace@example.com',
            role: 'Candidate',
            status: 'active'),
      ];

  static List<AdminSubscriptionRecord> _seedSubscriptions() {
    final now = DateTime.now();
    return [
      AdminSubscriptionRecord(
          id: 's-4101',
          accountName: 'Northstar Labs',
          email: 'dare@example.com',
          plan: 'Growth',
          status: 'active',
          renewsAt: now.add(const Duration(days: 19)).toIso8601String()),
      AdminSubscriptionRecord(
          id: 's-4102',
          accountName: 'Mosaic Health',
          email: 'mariam@example.com',
          plan: 'Scale',
          status: 'active',
          renewsAt: now.add(const Duration(days: 6)).toIso8601String()),
      AdminSubscriptionRecord(
          id: 's-4103',
          accountName: 'BrightPath',
          email: 'admin@brightpath.example',
          plan: 'Starter',
          status: 'past_due',
          renewsAt: now.subtract(const Duration(days: 2)).toIso8601String()),
      AdminSubscriptionRecord(
          id: 's-4104',
          accountName: 'Tandem Works',
          email: 'samuel@example.com',
          plan: 'Growth',
          status: 'trialing',
          renewsAt: now.add(const Duration(days: 13)).toIso8601String()),
      AdminSubscriptionRecord(
          id: 's-4105',
          accountName: 'Coastline',
          email: 'emeka@example.com',
          plan: 'Starter',
          status: 'canceled',
          renewsAt: now.subtract(const Duration(days: 17)).toIso8601String()),
    ];
  }

  static List<AdminJobRecord> _seedJobs() {
    final now = DateTime.now();
    return [
      _job('j-1001', 'Senior Product Designer', 'Northstar Labs', 'Lagos',
          'published', 18, now.subtract(const Duration(days: 2))),
      _job('j-1002', 'Backend Engineer', 'Mosaic Health', 'Remote', 'published',
          31, now.subtract(const Duration(days: 3))),
      _job('j-1003', 'Customer Success Lead', 'BrightPath', 'Abuja',
          'published', 12, now.subtract(const Duration(days: 5))),
      _job('j-1004', 'Growth Marketing Manager', 'KoraPay', 'Lagos',
          'published', 24, now.subtract(const Duration(days: 6))),
      _job('j-1005', 'Data Analyst', 'Northstar Labs', 'Remote', 'draft', 0,
          now.subtract(const Duration(days: 8))),
      _job('j-1006', 'People Operations Partner', 'Tandem Works', 'Ibadan',
          'published', 9, now.subtract(const Duration(days: 10))),
      _job('j-1007', 'Mobile Engineer', 'Mosaic Health', 'Remote', 'closed', 43,
          now.subtract(const Duration(days: 13))),
      _job('j-1008', 'Finance Associate', 'Coastline', 'Lagos', 'published', 15,
          now.subtract(const Duration(days: 15))),
      _job('j-1009', 'UX Researcher', 'BrightPath', 'Remote', 'published', 21,
          now.subtract(const Duration(days: 18))),
      _job('j-1010', 'Operations Coordinator', 'Tandem Works', 'Abuja', 'draft',
          0, now.subtract(const Duration(days: 21))),
      _job('j-1011', 'Platform Engineer', 'KoraPay', 'Lagos', 'published', 37,
          now.subtract(const Duration(days: 25))),
      _job('j-1012', 'Recruitment Specialist', 'Coastline', 'Remote', 'closed',
          28, now.subtract(const Duration(days: 31))),
      _job('j-1013', 'Sales Executive', 'Northstar Labs', 'Port Harcourt',
          'published', 11, now.subtract(const Duration(days: 35))),
      _job('j-1014', 'QA Automation Engineer', 'Mosaic Health', 'Remote',
          'published', 16, now.subtract(const Duration(days: 41))),
      _job('j-1015', 'Content Strategist', 'BrightPath', 'Lagos', 'draft', 0,
          now.subtract(const Duration(days: 46))),
    ];
  }

  static AdminJobRecord _job(String id, String title, String company,
          String location, String status, int applicants, DateTime createdAt) =>
      AdminJobRecord(
        id: id,
        title: title,
        companyName: company,
        location: location,
        status: status,
        applicantCount: applicants,
        createdAt: createdAt,
      );

  static List<AdminTicketRecord> _seedTickets() {
    final now = DateTime.now();
    return [
      AdminTicketRecord(
          id: 't-2041',
          subject: 'Unable to publish a job',
          message:
              'The publish button returns an error even though the form is complete.',
          requesterName: 'Dare Omotayo',
          requesterEmail: 'dare@example.com',
          category: 'Jobs',
          status: 'open',
          priority: 'high',
          createdAt: now.subtract(const Duration(hours: 2))),
      AdminTicketRecord(
          id: 't-2042',
          subject: 'Subscription payment not reflected',
          message: 'My card was charged but the plan still shows as pending.',
          requesterName: 'Mariam Bello',
          requesterEmail: 'mariam@example.com',
          category: 'Billing',
          status: 'in_progress',
          priority: 'high',
          createdAt: now.subtract(const Duration(hours: 7))),
      AdminTicketRecord(
          id: 't-2043',
          subject: 'Cannot invite a teammate',
          message: 'The invite link expires immediately after it is created.',
          requesterName: 'Chidi Eze',
          requesterEmail: 'chidi@example.com',
          category: 'Account access',
          status: 'open',
          priority: 'normal',
          createdAt: now.subtract(const Duration(days: 1))),
      AdminTicketRecord(
          id: 't-2044',
          subject: 'Candidate profile details are missing',
          message:
              'Several candidate profiles do not show their portfolio links.',
          requesterName: 'Tola Akin',
          requesterEmail: 'tola@example.com',
          category: 'Candidates',
          status: 'open',
          priority: 'normal',
          createdAt: now.subtract(const Duration(days: 2))),
      AdminTicketRecord(
          id: 't-2045',
          subject: 'Request to update company name',
          message: 'Please help update our company profile after a rebrand.',
          requesterName: 'Samuel Okafor',
          requesterEmail: 'samuel@example.com',
          category: 'Company profile',
          status: 'resolved',
          priority: 'low',
          createdAt: now.subtract(const Duration(days: 3))),
      AdminTicketRecord(
          id: 't-2046',
          subject: 'Interview email was not sent',
          message:
              'The candidate did not receive the interview invitation email.',
          requesterName: 'Aisha Yusuf',
          requesterEmail: 'aisha@example.com',
          category: 'Interviews',
          status: 'in_progress',
          priority: 'normal',
          createdAt: now.subtract(const Duration(days: 4))),
      AdminTicketRecord(
          id: 't-2047',
          subject: 'CV upload is stuck',
          message: 'The upload progress remains at 90% for every PDF.',
          requesterName: 'Emeka Nwosu',
          requesterEmail: 'emeka@example.com',
          category: 'CV upload',
          status: 'resolved',
          priority: 'normal',
          createdAt: now.subtract(const Duration(days: 6))),
      AdminTicketRecord(
          id: 't-2048',
          subject: 'Need an invoice for last month',
          message:
              'Could you send the invoice for our previous billing period?',
          requesterName: 'Zainab Musa',
          requesterEmail: 'zainab@example.com',
          category: 'Billing',
          status: 'open',
          priority: 'low',
          createdAt: now.subtract(const Duration(days: 8))),
      AdminTicketRecord(
          id: 't-2049',
          subject: 'Hiring pipeline stage disappeared',
          message:
              'Our assessment stage is no longer visible in a saved workflow.',
          requesterName: 'Femi James',
          requesterEmail: 'femi@example.com',
          category: 'Hiring pipelines',
          status: 'in_progress',
          priority: 'high',
          createdAt: now.subtract(const Duration(days: 9))),
      AdminTicketRecord(
          id: 't-2050',
          subject: 'Profile verification question',
          message: 'What document should I upload to complete verification?',
          requesterName: 'Grace Obi',
          requesterEmail: 'grace@example.com',
          category: 'Verification',
          status: 'resolved',
          priority: 'low',
          createdAt: now.subtract(const Duration(days: 11))),
    ];
  }

  List<Map<String, dynamic>> _listFrom(dynamic data, List<String> keys) {
    if (data is List) {
      return data.whereType<Map>().map(Map<String, dynamic>.from).toList();
    }
    if (data is Map) {
      for (final key in keys) {
        final value = data[key];
        if (value is List) {
          return value.whereType<Map>().map(Map<String, dynamic>.from).toList();
        }
      }
    }
    return const [];
  }

  Future<dynamic> _request(Future<Response<dynamic>> Function() call) async {
    try {
      final response = await call();
      final body = response.data;
      return body is Map && body.containsKey('data') ? body['data'] : body;
    } on DioException catch (error) {
      final body = error.response?.data;
      final status = error.response?.statusCode;
      if (status == 401) {
        throw Exception('Your admin session is missing or expired. Sign in again, then retry.');
      }
      if (status == 403) {
        throw Exception('This account is signed in but does not have admin access.');
      }
      if (status == 404) {
        throw Exception('The admin endpoint was not found. The backend deployment may be out of date.');
      }

      if (body is Map) {
        final details = body['details'];
        if (details is List && details.isNotEmpty) {
          final problems = details.whereType<Map>().map((detail) {
            final field = (detail['path'] ?? '').toString();
            final message = (detail['message'] ?? '').toString();
            return field.isEmpty ? message : '$field: $message';
          }).where((message) => message.isNotEmpty).toList();
          if (problems.isNotEmpty) {
            throw Exception('${body['error'] ?? 'Validation failed'}: ${problems.join('; ')}');
          }
        }
        final message = body['message'] ?? body['error'];
        if (message is String && message.trim().isNotEmpty) {
          throw Exception(message.trim());
        }
      }

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.sendTimeout) {
        throw Exception('The admin API took too long to respond. Please retry.');
      }
      if (error.type == DioExceptionType.connectionError) {
        throw Exception('Could not connect to the admin API. It may be starting up; retry in a moment.');
      }
      if (status != null && status >= 500) {
        throw Exception('The server encountered an error (HTTP $status). Please retry; if it continues, share this status with support.');
      }
      throw Exception('Admin request failed${status == null ? '' : ' (HTTP $status)'}. Please retry.');
    }
  }
}
