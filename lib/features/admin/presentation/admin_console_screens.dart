import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:talentbridge/core/theme/brand_color.dart';
import 'package:talentbridge/core/widgets/app_toast.dart';
import 'package:talentbridge/features/auth/application/auth_provider.dart';
import 'package:talentbridge/core/router/return_destination.dart';
import '../application/admin_provider.dart';
import '../data/admin_repository.dart';
import '../data/models/admin_models.dart';

class AdminOverviewScreen extends ConsumerWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(adminOverviewProvider);
    return _AdminPage(
      title: 'Admin overview',
      subtitle:
          'Platform activity, account access, and billing health.',
      child: LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 920
            ? 3
            : constraints.maxWidth >= 560
                ? 2
                : 1;
        final cardWidth = (constraints.maxWidth - 16 * (columns - 1)) / columns;
        final cards = [
          _AdminActionCard(
            icon: Icons.people_outline,
            title: 'Users',
            description: 'Review accounts and suspend or reactivate users.',
            onTap: () => context.go('/admin/users'),
          ),
          _AdminActionCard(
            icon: Icons.work_outline,
            title: 'Jobs',
            description: 'Browse all platform job postings by page.',
            onTap: () => context.go('/admin/jobs'),
          ),
          _AdminActionCard(
            icon: Icons.payments_outlined,
            title: 'Subscriptions',
            description: 'Check plans, account status, and renewal dates.',
            onTap: () => context.go('/admin/subscriptions'),
          ),
          _AdminActionCard(
            icon: Icons.query_stats_outlined,
            title: 'Tracking',
            description: 'Review profile completion and app activity.',
            onTap: () => context.go('/admin/tracking'),
          ),
        ];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(26),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF101C42), Color(0xFF2B3D6A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x24101C42),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: LayoutBuilder(builder: (context, panelConstraints) {
                final compact = panelConstraints.maxWidth < 560;
                final intro = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .1),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.shield_moon_outlined,
                            color: Color(0xFFFFB36F), size: 15),
                        SizedBox(width: 7),
                        Text('ADMIN CONTROL CENTER',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: .8)),
                      ]),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Everything your platform needs,\nin one place.',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 23 : 29,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Keep an eye on hiring activity, accounts, and subscriptions.',
                      style: TextStyle(
                          color: Color(0xFFD4DCEE), fontSize: 13, height: 1.5),
                    ),
                  ],
                );
                final stats = Wrap(spacing: 10, runSpacing: 10, children: [
                  _AdminWelcomeStat(
                      label: 'Platform users',
                      value: overview.isLoading
                          ? '…'
                          : overview.valueOrNull == null
                              ? '—'
                              : '${overview.valueOrNull!.users}',
                      icon: Icons.groups_rounded),
                  _AdminWelcomeStat(
                      label: 'Live jobs',
                      value: overview.isLoading
                          ? '…'
                          : overview.valueOrNull == null
                              ? '—'
                              : '${overview.valueOrNull!.activeJobs}',
                      icon: Icons.bolt_rounded),
                ]);
                return compact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [intro, const SizedBox(height: 22), stats],
                      )
                    : Row(children: [
                        Expanded(child: intro),
                        const SizedBox(width: 20),
                        stats,
                      ]);
              }),
            ),
            const SizedBox(height: 24),
            const _AdminSectionHeading(
                title: 'Platform snapshot',
                subtitle: 'Key activity and account health'),
            const SizedBox(height: 12),
            if (overview.hasValue)
              Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  _AdminMetricCard(
                      label: 'Total users',
                      value: '${overview.value!.users}',
                      detail:
                          '${overview.value!.recruiters} recruiters · ${overview.value!.candidates} candidates',
                      icon: Icons.groups_2_rounded,
                      accent: const Color(0xFF625BCE),
                      width: cardWidth),
                  _AdminMetricCard(
                      label: 'Job listings',
                      value: '${overview.value!.jobs}',
                      detail: '${overview.value!.activeJobs} currently published',
                      icon: Icons.work_history_rounded,
                      accent: BrandColors.orange,
                      width: cardWidth),
                  _AdminMetricCard(
                      label: 'Applications',
                      value: '${overview.value!.applications}',
                      detail: '${overview.value!.companies} companies',
                      icon: Icons.assignment_turned_in_rounded,
                      accent: const Color(0xFF239B78),
                      width: cardWidth),
                  _AdminMetricCard(
                      label: 'Active subscriptions',
                      value: '${overview.value!.activeSubscriptions}',
                      detail:
                          '${overview.value!.upcomingRenewals} renewals in 30 days',
                      icon: Icons.credit_card_rounded,
                      accent: const Color(0xFF3478C9),
                      width: cardWidth),
                  _AdminMetricCard(
                      label: 'Past due',
                      value: '${overview.value!.pastDueSubscriptions}',
                      detail:
                          '${overview.value!.plans} active plans · ${overview.value!.webhookEvents} webhook events processed',
                      icon: Icons.warning_amber_rounded,
                      accent: const Color(0xFFC95950),
                      width: cardWidth),
                ],
              )
            else if (overview.hasError)
              SizedBox(
                width: constraints.maxWidth,
                child: _ErrorState(
                    message: _friendlyError(overview.error!),
                    onRetry: () => ref.invalidate(adminOverviewProvider)),
              )
            else
              const _LoadingState(),
            if (overview.hasValue) ...[
              const SizedBox(height: 16),
              _RegistrationTrendCard(
                total: overview.value!.registrationsTotal,
                thisWeek: overview.value!.registrationsThisWeek,
                lastWeek: overview.value!.registrationsLastWeek,
                weeks: overview.value!.weeklyRegistrations,
              ),
            ],
            const SizedBox(height: 28),
            const _AdminSectionHeading(
                title: 'Admin tools',
                subtitle: 'Jump straight to the areas you manage most'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final card in cards)
                  SizedBox(width: cardWidth, child: card),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _RegistrationTrendCard extends StatelessWidget {
  const _RegistrationTrendCard({
    required this.total,
    required this.thisWeek,
    required this.lastWeek,
    required this.weeks,
  });

  final int total;
  final int thisWeek;
  final int lastWeek;
  final List<AdminWeeklyRegistration> weeks;

  @override
  Widget build(BuildContext context) {
    const recruiterColor = BrandColors.orange;
    const candidateColor = Color(0xFF625BCE);
    final maxCount = weeks.fold<int>(0, (value, week) =>
        week.total > value ? week.total : value);
    final change = thisWeek - lastWeek;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EBF1)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 12,
          spacing: 16,
          children: [
            const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('New registrations', style: TextStyle(
                color: BrandColors.navy, fontSize: 16, fontWeight: FontWeight.w800)),
              SizedBox(height: 3),
              Text('Candidates and recruiters · Monday–Sunday, Nigeria time',
                style: TextStyle(color: BrandColors.muted, fontSize: 11.5)),
            ]),
            Text('$total registered', style: const TextStyle(
              color: BrandColors.navy, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 18),
        Wrap(spacing: 24, runSpacing: 8, children: [
          _RegistrationStat(label: 'This week', value: thisWeek),
          _RegistrationStat(label: 'Last week', value: lastWeek),
          Text(
            change == 0 ? 'No change from last week' :
              '${change > 0 ? '+' : ''}$change from last week',
            style: TextStyle(
              color: change >= 0 ? const Color(0xFF23845B) : const Color(0xFFB54745),
              fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ]),
        const SizedBox(height: 18),
        SizedBox(
          height: 142,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final week in weeks)
              Expanded(
                child: Tooltip(
                  message: '${DateFormat.yMMMd().format(week.weekStart.toLocal())}\n'
                      '${week.candidates} candidates · ${week.recruiters} recruiters',
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${week.total}', style: const TextStyle(
                        color: BrandColors.navy, fontSize: 10, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      SizedBox(
                        height: 94,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 18,
                            height: maxCount == 0
                                ? 3
                                : (week.total / maxCount * 86).clamp(3, 86).toDouble(),
                            decoration: BoxDecoration(
                              color: week.total == 0 ? const Color(0xFFE8EBF1) : null,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: week.total == 0 ? null : Column(
                              children: [
                                if (week.candidates > 0)
                                  Expanded(flex: week.candidates, child: Container(color: candidateColor)),
                                if (week.recruiters > 0)
                                  Expanded(flex: week.recruiters, child: Container(color: recruiterColor)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(DateFormat.Md().format(week.weekStart.toLocal()),
                        maxLines: 1, style: const TextStyle(color: BrandColors.muted, fontSize: 9)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 16, runSpacing: 6, children: [
          _RegistrationLegend(color: candidateColor, label: 'Candidates'),
          _RegistrationLegend(color: recruiterColor, label: 'Recruiters'),
        ]),
      ]),
    );
  }
}

class _RegistrationStat extends StatelessWidget {
  const _RegistrationStat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => RichText(text: TextSpan(
    style: const TextStyle(color: BrandColors.muted, fontSize: 12),
    children: [
      TextSpan(text: '$label  ', style: const TextStyle(fontWeight: FontWeight.w600)),
      TextSpan(text: '$value', style: const TextStyle(color: BrandColors.navy, fontWeight: FontWeight.w800)),
    ],
  ));
}

class _RegistrationLegend extends StatelessWidget {
  const _RegistrationLegend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 6),
    Text(label, style: const TextStyle(color: BrandColors.muted, fontSize: 11)),
  ]);
}

class _AdminMetricCard extends StatelessWidget {
  const _AdminMetricCard(
      {required this.label,
      required this.value,
      required this.detail,
      required this.icon,
      required this.accent,
      required this.width});
  final String label, value, detail;
  final IconData icon;
  final Color accent;
  final double width;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8EBF1)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0B19284B),
                  blurRadius: 18,
                  offset: Offset(0, 7)),
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: accent.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(13)),
            child: Icon(icon, color: accent, size: 21),
          ),
          const SizedBox(height: 16),
          Text(label,
              style: const TextStyle(
                  color: BrandColors.muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(value,
              style: const TextStyle(
                  color: BrandColors.navy,
                  fontSize: 29,
                  height: 1.1,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(detail,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: BrandColors.muted, fontSize: 11, height: 1.4)),
        ]),
      );
}

class _AdminWelcomeStat extends StatelessWidget {
  const _AdminWelcomeStat(
      {required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: 142,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white.withValues(alpha: .13)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: const Color(0xFFFFB36F), size: 20),
          const SizedBox(height: 13),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: Color(0xFFD4DCEE), fontSize: 11)),
        ]),
      );
}

class _AdminSectionHeading extends StatelessWidget {
  const _AdminSectionHeading({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: BrandColors.navy,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(subtitle,
              style: const TextStyle(color: BrandColors.muted, fontSize: 12)),
        ],
      );
}

class AdminTrackingScreen extends ConsumerStatefulWidget {
  const AdminTrackingScreen({super.key});

  @override
  ConsumerState<AdminTrackingScreen> createState() => _AdminTrackingScreenState();
}

class _AdminTrackingScreenState extends ConsumerState<AdminTrackingScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final summary = ref.watch(adminTrackingProvider(_days));
    return _AdminPage(
      title: 'Tracking',
      subtitle: 'Profile progress and recorded activity across the app.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Align(
          alignment: Alignment.centerRight,
          child: DropdownButton<int>(
            value: _days,
            onChanged: (value) => setState(() => _days = value ?? 30),
            items: const [7, 30, 90, 365].map((days) => DropdownMenuItem(
              value: days, child: Text('Last $days days'),
            )).toList(),
          ),
        ),
        const SizedBox(height: 12),
        summary.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminTrackingProvider(_days)),
          ),
          data: (data) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            LayoutBuilder(builder: (context, constraints) {
              final width = constraints.maxWidth >= 720
                  ? (constraints.maxWidth - 24) / 4
                  : constraints.maxWidth >= 420
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
              final metrics = [
                ('Registrations', '${data.registrations}', Icons.person_add_alt_1_outlined),
                ('Complete profiles', '${data.profilesComplete}', Icons.verified_outlined),
                ('Average completion', '${data.averageProfileCompletion}%', Icons.donut_large_outlined),
                ('Tracked events', '${data.trackedEvents}', Icons.insights_outlined),
              ];
              return Wrap(spacing: 8, runSpacing: 8, children: [
                for (final metric in metrics)
                  SizedBox(width: width, child: _AdminMetricCard(
                    label: metric.$1,
                    value: metric.$2,
                    detail: metric.$1 == 'Complete profiles'
                        ? '${data.profilesIncomplete} incomplete · ${data.profilesNotStarted} not started'
                        : metric.$1 == 'Tracked events'
                            ? '${data.activeUsers} active users in period'
                            : 'Across candidate accounts',
                    icon: metric.$3,
                    accent: BrandColors.navy,
                    width: width,
                  )),
              ]);
            }),
            const SizedBox(height: 24),
            const _AdminSectionHeading(
              title: 'Conversion activity',
              subtitle: 'Recorded during the selected date range.',
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Chip(label: Text('Signups · ${data.registeredInPeriod}')),
              Chip(label: Text('Email verified · ${data.emailVerifiedInPeriod}')),
              Chip(label: Text('Logins · ${data.loginsInPeriod}')),
              Chip(label: Text('Profiles completed · ${data.profilesCompletedInPeriod}')),
              Chip(label: Text('Job suggestions shown · ${data.jobRecommendationsShown}')),
              Chip(label: Text('Job suggestions opened · ${data.jobRecommendationsOpened}')),
              Chip(label: Text('Applications submitted · ${data.applicationsSubmitted}')),
            ]),
            const SizedBox(height: 24),
            const _AdminSectionHeading(
              title: 'Profile completion gaps',
              subtitle: 'Candidates missing each required profile item.',
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final row in data.incompleteReasons)
                Chip(label: Text('${row['field']} · ${row['count']}')),
            ]),
            const SizedBox(height: 24),
            const _AdminSectionHeading(
              title: 'Activity by area',
              subtitle: 'Successful changes and screen visits recorded from app sessions.',
            ),
            const SizedBox(height: 10),
            if (data.byCategory.isEmpty)
              const Text('No activity recorded in this period.', style: TextStyle(color: BrandColors.muted))
            else
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final row in data.byCategory)
                  Chip(label: Text('${row['category']} · ${row['count']}')),
              ]),
            const SizedBox(height: 24),
            const _AdminSectionHeading(
              title: 'Recent activity',
              subtitle: 'Latest recorded actions. Event details exclude passwords and profile content.',
            ),
            const SizedBox(height: 10),
            if (data.recent.isEmpty)
              const _EmptyState(title: 'No recent activity', message: 'Activity will appear as people use the app.')
            else
              for (final event in data.recent)
                Card(
                  margin: const EdgeInsets.only(bottom: 7),
                  child: ListTile(
                    leading: Icon(event['category'] == 'navigation'
                        ? Icons.open_in_new : Icons.bolt_outlined),
                    title: Text(event['event']?.toString() ?? 'Activity'),
                    subtitle: Text([
                      event['actor'] is Map
                          ? (event['actor']['name']?.toString().isNotEmpty == true
                              ? event['actor']['name'].toString()
                              : event['actor']['email'].toString())
                          : 'Account unavailable',
                      event['surface']?.toString() ?? '',
                      event['role']?.toString() ?? '',
                    ].where((value) => value.isNotEmpty).join(' · ')),
                    trailing: Text(_trackingTime(event['createdAt'])),
                  ),
                ),
          ]),
        ),
      ]),
    );
  }
}

String _trackingTime(dynamic value) {
  final date = DateTime.tryParse(value?.toString() ?? '');
  return date == null ? '' : DateFormat.Md().add_jm().format(date.toLocal());
}

class AdminAiUsageScreen extends ConsumerStatefulWidget {
  const AdminAiUsageScreen({super.key});
  @override
  ConsumerState<AdminAiUsageScreen> createState() => _AdminAiUsageScreenState();
}

class _AdminAiUsageScreenState extends ConsumerState<AdminAiUsageScreen> {
  int _days = 30;

  @override
  Widget build(BuildContext context) {
    final usage = ref.watch(adminAiUsageProvider(_days));
    return _AdminPage(
      title: 'Automation usage',
      subtitle: 'See which automated workflows and models are consuming tokens.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          children: [
            const Expanded(
              child: _AdminSectionHeading(
                  title: 'AI activity',
                  subtitle: 'Token use, requests, and model health'),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFE8EBF1)),
              ),
              child: DropdownButton<int>(
                value: _days,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(14),
                onChanged: (value) =>
                    value == null ? null : setState(() => _days = value),
                items: const [7, 30, 90]
                    .map((days) => DropdownMenuItem(
                        value: days, child: Text('Last $days days')))
                    .toList(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        usage.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminAiUsageProvider(_days)),
          ),
          data: (summary) => _AiUsageContent(summary: summary),
        ),
      ]),
    );
  }
}

class _AiUsageContent extends StatelessWidget {
  const _AiUsageContent({required this.summary});
  final AdminAiUsageSummary summary;

  int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  String _count(Object? value) => _int(value)
      .toString()
      .replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) {
        const gap = 10.0;
        final columns = constraints.maxWidth >= 900
            ? 4
            : constraints.maxWidth >= 540
                ? 2
                : 1;
        final tileWidth =
            (constraints.maxWidth - gap * (columns - 1)) / columns;
        final totals = summary.totals;
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: gap, runSpacing: gap, children: [
            _AiUsageMetric(
                label: 'Total tokens',
                value: _count(totals['totalTokens']),
                detail: 'prompt + completion',
                icon: Icons.token_rounded,
                accent: const Color(0xFF625BCE),
                width: tileWidth),
            _AiUsageMetric(
                label: 'Prompt tokens',
                value: _count(totals['promptTokens']),
                detail: 'input to Groq',
                icon: Icons.input_rounded,
                accent: const Color(0xFF3478C9),
                width: tileWidth),
            _AiUsageMetric(
                label: 'Completion tokens',
                value: _count(totals['completionTokens']),
                detail: 'generated output',
                icon: Icons.auto_awesome_rounded,
                accent: BrandColors.orange,
                width: tileWidth),
            _AiUsageMetric(
                label: 'Requests / quota errors',
                value:
                    '${_count(totals['requests'])} / ${_count(totals['quotaErrors'])}',
                detail: '${_count(totals['errors'])} failed attempts total',
                icon: Icons.sync_alt_rounded,
                accent: const Color(0xFF239B78),
                width: tileWidth),
          ]),
          const SizedBox(height: 22),
          _usageSection(
              'Usage by workflow',
              summary.byOperation,
              (row) => '${row['operation'] ?? 'Unknown'}',
              (row) =>
                  '${_count(row['totalTokens'])} tokens · ${_count(row['requests'])} attempts · ${_count(row['errors'])} errors'),
          _usageSection(
              'Usage by model',
              summary.byModel,
              (row) => '${row['model'] ?? 'Unknown'}',
              (row) =>
                  '${_count(row['totalTokens'])} tokens · ${_count(row['requests'])} requests'),
          _usageSection(
              'Key rotation',
              summary.byKeySlot,
              (row) => (row['keySlot'] as num?)?.toInt() == 0
                  ? 'No configured key'
                  : 'Key slot ${row['keySlot']}',
              (row) =>
                  '${_count(row['totalTokens'])} tokens · ${_count(row['requests'])} attempts · ${_count(row['quotaErrors'])} quota errors'),
          _usageSection(
              'Daily usage (UTC)',
              summary.byDay.reversed.take(14).toList(),
              (row) => '${row['date'] ?? 'Unknown date'}',
              (row) =>
                  '${_count(row['totalTokens'])} tokens · ${_count(row['requests'])} attempts · ${_count(row['errors'])} errors'),
          _usageSection(
              'Recent requests',
              summary.recent,
              (row) =>
                  '${row['operation'] ?? 'Automation request'} · ${row['model'] ?? ''}',
              (row) =>
                  '${row['status']} · ${_count(row['totalTokens'])} tokens · key slot ${row['keySlot']} · ${row['errorType'] ?? 'no error'}'),
          if (summary.totals['requests'] == 0)
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                    'No Groq usage has been recorded for this period yet. Records start appearing as automated requests run.',
                    style: TextStyle(color: BrandColors.muted))),
        ]);
      });

  Widget _usageSection(
          String title,
          List<Map<String, dynamic>> rows,
          String Function(Map<String, dynamic>) titleFor,
          String Function(Map<String, dynamic>) detailFor) =>
      Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EBF1)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0819284B),
                blurRadius: 16,
                offset: Offset(0, 5)),
          ],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: BrandColors.navy)),
          const SizedBox(height: 12),
          if (rows.isEmpty)
            const Text('No data yet.',
                style: TextStyle(fontSize: 12, color: BrandColors.muted)),
          for (final row in rows)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                  color: const Color(0xFFF7F8FC),
                  borderRadius: BorderRadius.circular(12)),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titleFor(row),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            color: BrandColors.navy)),
                    const SizedBox(height: 4),
                    Text(detailFor(row),
                        style: const TextStyle(
                            fontSize: 11, color: BrandColors.muted)),
                  ]),
            ),
        ]),
      );
}

class _AiUsageMetric extends StatelessWidget {
  const _AiUsageMetric(
      {required this.label,
      required this.value,
      required this.detail,
      required this.icon,
      required this.accent,
      required this.width});
  final String label, value, detail;
  final IconData icon;
  final Color accent;
  final double width;
  @override
  Widget build(BuildContext context) => Container(
        width: width,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: const Color(0xFFE8EBF1)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x0819284B),
                  blurRadius: 16,
                  offset: Offset(0, 5)),
            ]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: accent.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(height: 13),
          Text(label,
              style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: BrandColors.muted)),
          const SizedBox(height: 6),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: BrandColors.navy)),
          const SizedBox(height: 3),
          Text(detail,
              style: const TextStyle(fontSize: 10, color: BrandColors.muted)),
        ]),
      );
}

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  final _search = TextEditingController();
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = (page: _page, search: _search.text.trim());
    final users = ref.watch(adminUsersProvider(query));
    final currentUser = ref.watch(authProvider).user;
    return _AdminPage(
      title: 'Users',
      subtitle: 'Review user accounts and manage access.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() => _page = 1),
          decoration: _adminSearchDecoration('Search name, email, or role'),
        ),
        const SizedBox(height: 16),
        users.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminUsersProvider),
          ),
          data: (result) {
            final query = _search.text.trim().toLowerCase();
            if (result.items.isEmpty) {
              return _EmptyState(
                title: query.isEmpty ? 'No users found' : 'No matching users',
                message: query.isEmpty
                    ? 'User accounts will appear here when the admin API is connected.'
                    : 'Try a different name, email, or role.',
              );
            }
            return Column(children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Showing ${(result.page - 1) * result.limit + 1}–${(result.page * result.limit).clamp(0, result.total)} of ${result.total} users',
                  style:
                      const TextStyle(color: BrandColors.muted, fontSize: 12),
                ),
              ),
              const SizedBox(height: 9),
              for (final user in result.items)
                _UserCard(
                  user: user,
                  isCurrentUser: user.id == currentUser?.id ||
                      user.email.toLowerCase() ==
                          currentUser?.email.toLowerCase(),
                  onStatusChanged: () => _changeStatus(user),
                ),
              _PageControls(
                page: result.page,
                totalPages: result.totalPages,
                onPrevious:
                    result.page > 1 ? () => setState(() => _page--) : null,
                onNext: result.page < result.totalPages
                    ? () => setState(() => _page++)
                    : null,
              ),
            ]);
          },
        ),
      ]),
    );
  }

  Future<void> _changeStatus(AdminUserRecord user) async {
    final suspend = !user.isSuspended;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(suspend ? 'Suspend this user?' : 'Reactivate this user?'),
        content: Text(suspend
            ? 'This will prevent ${user.name} from using their account.'
            : 'This will restore access for ${user.name}.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor:
                  suspend ? const Color(0xFFB42318) : BrandColors.orange,
            ),
            child: Text(suspend ? 'Suspend user' : 'Reactivate'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(adminRepositoryProvider)
          .setUserSuspended(user.id, suspend);
      ref.invalidate(
          adminUsersProvider((page: _page, search: _search.text.trim())));
      if (mounted) {
        AppToast.success(
          context,
          suspend ? 'User suspended.' : 'User reactivated.',
        );
      }
    } catch (error) {
      if (mounted) AppToast.error(context, _friendlyError(error));
    }
  }
}

class AdminSubscriptionsScreen extends ConsumerWidget {
  const AdminSubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptions = ref.watch(adminSubscriptionsProvider);
    final billingHealth = ref.watch(adminBillingHealthProvider);
    return _AdminPage(
      title: 'Subscriptions',
      subtitle: 'View account plans and subscription status.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AdminSectionHeading(
              title: 'Billing health',
              subtitle: 'A quick read on renewals and payment activity'),
          const SizedBox(height: 12),
          subscriptions.when(
            loading: () => const _LoadingState(),
            error: (error, _) => _ErrorState(
              message: _friendlyError(error),
              onRetry: () => ref.invalidate(adminSubscriptionsProvider),
            ),
            data: (records) => Column(children: [
              if (billingHealth.hasValue)
                _BillingHealthStrip(summary: billingHealth.value!),
              if (billingHealth.hasError)
                _ErrorState(
                  message: _friendlyError(billingHealth.error!),
                  onRetry: () => ref.invalidate(adminBillingHealthProvider),
                ),
              if (records.isEmpty)
                const _EmptyState(
                  title: 'No subscriptions found',
                  message:
                      'Subscription records will appear here when a company or recruiter subscribes.',
                )
              else
                for (final record in records)
                  _SubscriptionCard(subscription: record),
            ]),
          ),
        ],
      ),
    );
  }
}

class _BillingHealthStrip extends StatelessWidget {
  const _BillingHealthStrip({required this.summary});
  final AdminBillingHealth summary;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: LayoutBuilder(builder: (context, constraints) {
          const gap = 12.0;
          final columns = constraints.maxWidth >= 900
              ? 4
              : constraints.maxWidth >= 560
                  ? 2
                  : 1;
          final width =
              (constraints.maxWidth - gap * (columns - 1)) / columns;
          final cards = <(String, int, String, IconData, Color)>[
            ('Active', summary.active, 'subscriptions', Icons.check_circle_rounded,
                const Color(0xFF239B78)),
            ('Past due', summary.pastDue, 'need attention', Icons.warning_rounded,
                const Color(0xFFC95950)),
            ('Upcoming', summary.renewalsNext30Days, 'renewals in 30 days',
                Icons.event_available_rounded, const Color(0xFF3478C9)),
            (
              'Payment setup',
              summary.planCount,
              '${summary.processedWebhooks} webhook events processed',
              Icons.receipt_long_rounded,
              const Color(0xFF625BCE),
            ),
          ];
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (final (label, value, detail, icon, accent) in cards)
              Container(
                  width: width,
                  padding: const EdgeInsets.all(17),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: const Color(0xFFE8EBF1)),
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x0819284B),
                            blurRadius: 16,
                            offset: Offset(0, 5)),
                      ]),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(icon, color: accent, size: 19),
                        ),
                        const SizedBox(height: 12),
                        Text(label,
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: BrandColors.muted)),
                        const SizedBox(height: 4),
                        Text('$value',
                            style: const TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w800,
                                color: BrandColors.navy)),
                        Text(detail,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11,
                                height: 1.35,
                                color: BrandColors.muted)),
                      ])),
          ]);
        }),
      );
}

class AdminJobsScreen extends ConsumerStatefulWidget {
  const AdminJobsScreen({super.key});

  @override
  ConsumerState<AdminJobsScreen> createState() => _AdminJobsScreenState();
}

class _AdminJobsScreenState extends ConsumerState<AdminJobsScreen> {
  final _search = TextEditingController();
  final Set<String> _publishingJobIds = {};
  int _page = 1;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = (page: _page, search: _search.text.trim());
    final jobs = ref.watch(adminJobsProvider(query));
    final externalJobs = ref.watch(adminExternalJobsProvider(query));
    final linkedIn = ref.watch(adminCompanyLinkedInStatusProvider);
    return _AdminPage(
      title: 'All jobs',
      subtitle: 'Review job postings across the platform.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final heading = const _AdminSectionHeading(
                title: 'Platform listings',
                subtitle: 'Jobs published by recruiters across TalentBridge');
            final action = FilledButton.icon(
              onPressed: _createExternalJob,
              icon: const Icon(Icons.add),
              label: const Text('Add external listing'),
            );
            if (constraints.maxWidth < 520) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, const SizedBox(height: 10), action],
              );
            }
            return Row(children: [
              Expanded(child: heading),
              action,
            ]);
          },
        ),
        const SizedBox(height: 14),
        _LinkedInConnectionCard(
          status: linkedIn,
          onConnect: _connectCompanyLinkedIn,
          onRefresh: () => ref.invalidate(adminCompanyLinkedInStatusProvider),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() => _page = 1),
          decoration:
              _adminSearchDecoration('Search title, company, or location'),
        ),
        const SizedBox(height: 14),
        jobs.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminJobsProvider(query)),
          ),
          data: (result) => result.items.isEmpty
              ? const _EmptyState(
                  title: 'No jobs found',
                  message: 'Try another search or check back later.',
                )
              : Column(children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('${result.total} jobs',
                        style: const TextStyle(
                            color: BrandColors.muted, fontSize: 12)),
                  ),
                  const SizedBox(height: 9),
                  for (final job in result.items)
                    _AdminJobCard(
                      job: job,
                      linkedInConnected:
                          linkedIn.valueOrNull?.connected == true,
                      isPublishing: _publishingJobIds.contains(job.id),
                      onPromote: () => _promoteJob(job),
                    ),
                  _PageControls(
                    page: result.page,
                    totalPages: result.totalPages,
                    onPrevious:
                        result.page > 1 ? () => setState(() => _page--) : null,
                    onNext: result.page < result.totalPages
                        ? () => setState(() => _page++)
                        : null,
                  ),
                ]),
        ),
        const SizedBox(height: 24),
        const _AdminSectionHeading(
            title: 'External listings',
            subtitle: 'Public listings with direct employer application links'),
        const SizedBox(height: 12),
        externalJobs.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminExternalJobsProvider(query))),
          data: (result) => result.items.isEmpty
              ? const _EmptyState(title: 'No external listings',
                  message: 'Create a public listing with an employer application link or email.')
              : Column(children: [
                  for (final listing in result.items)
                    _ExternalJobAdminCard(
                      job: listing,
                      onShare: () => _shareExternalJob(listing),
                      onEdit: () => _editExternalJob(listing),
                      onClose: () => _setExternalJobStatus(listing, 'closed'),
                      onDelete: () => _deleteExternalJob(listing)),
                  _PageControls(
                    page: result.page,
                    totalPages: result.totalPages,
                    onPrevious: result.page > 1 ? () => setState(() => _page--) : null,
                    onNext: result.page < result.totalPages ? () => setState(() => _page++) : null),
                ]),
        ),
      ]),
    );
  }

  Future<void> _connectCompanyLinkedIn() async {
    try {
      final uri = await ref
          .read(adminRepositoryProvider)
          .getCompanyLinkedInAuthorizationUrl();
      final opened = await launchUrl(uri, mode: LaunchMode.platformDefault);
      if (!opened && mounted) {
        AppToast.error(context, 'Could not open LinkedIn authorization.');
      }
    } catch (error) {
      if (mounted) AppToast.error(context, _friendlyError(error));
    }
  }

  Future<void> _promoteJob(AdminJobRecord job) async {
    if (_publishingJobIds.contains(job.id)) return;
    var confirmRetry = false;
    if (job.linkedInPromotionStatus == 'needs_review') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Check LinkedIn before retrying'),
          content: const Text(
              'LinkedIn did not confirm whether the first post was created. Check the company Page feed. Retrying without checking could publish a duplicate.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('I checked — retry'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      confirmRetry = true;
    }
    setState(() => _publishingJobIds.add(job.id));
    try {
      await ref
          .read(adminRepositoryProvider)
          .publishJobToCompanyLinkedIn(job.id, confirmRetry: confirmRetry);
      ref.invalidate(
          adminJobsProvider((page: _page, search: _search.text.trim())));
      if (mounted) AppToast.success(context, 'Job published to LinkedIn.');
    } catch (error) {
      ref.invalidate(
          adminJobsProvider((page: _page, search: _search.text.trim())));
      if (mounted) AppToast.error(context, _friendlyError(error));
    } finally {
      if (mounted) setState(() => _publishingJobIds.remove(job.id));
    }
  }

  Future<void> _createExternalJob() =>
      showCreateExternalListingDialog(context, ref);

  Future<void> _shareExternalJob(AdminJobRecord job) async {
    final shareUrl = sharedJobUrl(Uri.base, job.id).toString();
    await Clipboard.setData(ClipboardData(text: shareUrl));
    if (mounted) AppToast.success(context, 'Public job link copied.');
  }

  Future<void> _editExternalJob(AdminJobRecord job) async {
    await showCreateExternalListingDialog(context, ref, existing: job);
    ref.invalidate(adminExternalJobsProvider((page: _page, search: _search.text.trim())));
  }

  Future<void> _setExternalJobStatus(AdminJobRecord job, String status) async {
    try {
      await ref.read(adminRepositoryProvider).updateExternalJob(job.id, {'status': status});
      ref.invalidate(adminExternalJobsProvider((page: _page, search: _search.text.trim())));
      if (mounted) AppToast.success(context, 'Listing closed.');
    } catch (error) { if (mounted) AppToast.error(context, _friendlyError(error)); }
  }

  Future<void> _deleteExternalJob(AdminJobRecord job) async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Remove listing?'),
      content: Text('“${job.title}” will no longer be visible to candidates.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
      ],
    ));
    if (confirmed != true) return;
    try {
      await ref.read(adminRepositoryProvider).deleteExternalJob(job.id);
      ref.invalidate(adminExternalJobsProvider((page: _page, search: _search.text.trim())));
      if (mounted) AppToast.success(context, 'Listing removed.');
    } catch (error) { if (mounted) AppToast.error(context, _friendlyError(error)); }
  }
}

class _ExternalField extends StatelessWidget {
  const _ExternalField(this.controller, this.label, {this.maxLines = 1, this.isRequired = true, this.validator});
  final TextEditingController controller;
  final String label;
  final int maxLines;
  final bool isRequired;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: TextFormField(
      controller: controller,
      minLines: maxLines == 1 ? 1 : maxLines,
      maxLines: maxLines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      validator: (value) {
        if (isRequired && (value == null || value.trim().isEmpty)) return 'Required';
        return validator?.call(value);
      },
    ),
  );
}

/// Shared admin action used by the Jobs page and the shell's primary button.
Future<void> showCreateExternalListingDialog(
    BuildContext context, WidgetRef ref, {AdminJobRecord? existing}) async {
  final title = TextEditingController(text: existing?.title ?? '');
  final company = TextEditingController(text: existing?.companyName ?? '');
  final location = TextEditingController(text: existing?.location ?? '');
  final description = TextEditingController(text: existing?.description ?? '');
  final destination = TextEditingController(text: existing?.applicationMethod == 'email' ? existing?.applicationEmail : existing?.applicationUrl);
  final salaryMin = TextEditingController(text: existing?.minSalary?.toString() ?? '');
  final salaryMax = TextEditingController(text: existing?.maxSalary?.toString() ?? '');
  final currency = TextEditingController(text: existing?.currency ?? 'NGN');
  final skills = TextEditingController(text: existing?.requiredSkills.join(', ') ?? '');
  final minExperience = TextEditingController(text: existing?.minYearsOfExperience ?? '');
  final education = TextEditingController(text: existing?.educationLevel ?? '');
  final industry = TextEditingController(text: existing?.industry ?? '');
  final workplace = TextEditingController(text: existing?.workplaceType ?? '');
  final deadline = TextEditingController(text: existing?.applicationDeadline == null ? '' : DateFormat('yyyy-MM-dd').format(existing!.applicationDeadline!));
  final instructions = TextEditingController(text: existing?.applicationInstructions ?? '');
  var method = existing?.applicationMethod ?? 'website';
  var employment = existing?.employmentType ?? 'full_time';
  var isSubmitting = false;
  String? submitError;
  final formKey = GlobalKey<FormState>();
  final created = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: Text(existing == null ? 'Create external job listing' : 'Edit external job listing'),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _ExternalField(title, 'Job title', validator: (value) =>
                    value != null && value.trim().length < 3 ? 'Use at least 3 characters.' : null),
                _ExternalField(company, 'Employer / company', validator: (value) =>
                    value != null && value.trim().length < 2 ? 'Use at least 2 characters.' : null),
                _ExternalField(location, 'Location', validator: (value) =>
                    value != null && value.trim().length < 2 ? 'Use at least 2 characters.' : null),
                DropdownButtonFormField<String>(
                  value: employment,
                  decoration:
                      const InputDecoration(labelText: 'Employment type'),
                  items: const [
                    DropdownMenuItem(
                        value: 'full_time', child: Text('Full-time')),
                    DropdownMenuItem(
                        value: 'part_time', child: Text('Part-time')),
                    DropdownMenuItem(
                        value: 'contract', child: Text('Contract')),
                    DropdownMenuItem(
                        value: 'internship', child: Text('Internship')),
                  ],
                  onChanged: isSubmitting ? null : (value) => setDialogState(
                      () => employment = value ?? 'full_time'),
                ),
                _ExternalField(description, 'Job description', maxLines: 5,
                    validator: (value) => value != null && value.trim().length < 30
                        ? 'Enter at least 30 characters (${value.trim().length}/30).'
                        : value != null && value.trim().length > 12000
                            ? 'Keep the description under 12,000 characters.'
                            : null),
                Row(children: [
                  Expanded(child: _ExternalField(salaryMin, 'Minimum salary', isRequired: false, validator: (value) => value == null || value.trim().isEmpty || (num.tryParse(value.trim()) ?? -1) >= 0 ? null : 'Enter a non-negative amount')),
                  const SizedBox(width: 10),
                  Expanded(child: _ExternalField(salaryMax, 'Maximum salary', isRequired: false, validator: (value) => value == null || value.trim().isEmpty || (num.tryParse(value.trim()) ?? -1) >= 0 ? null : 'Enter a non-negative amount')),
                  const SizedBox(width: 10),
                  SizedBox(width: 90, child: _ExternalField(currency, 'Currency')),
                ]),
                _ExternalField(skills, 'Required skills (comma-separated)', isRequired: false),
                _ExternalField(minExperience, 'Minimum years of experience', isRequired: false),
                _ExternalField(education, 'Education level', isRequired: false),
                _ExternalField(industry, 'Industry', isRequired: false),
                DropdownButtonFormField<String>(
                  value: workplace.text.isEmpty ? null : workplace.text,
                  decoration: const InputDecoration(
                    labelText: 'Work arrangement',
                    helperText: 'Choose where this role is performed.',
                  ),
                  items: const [
                    DropdownMenuItem(value: 'remote', child: Text('Remote')),
                    DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
                    DropdownMenuItem(value: 'on_site', child: Text('On-site')),
                  ],
                  onChanged: isSubmitting
                      ? null
                      : (value) => setDialogState(
                            () => workplace.text = value ?? '',
                          ),
                ),
                _ExternalField(deadline, 'Application deadline (YYYY-MM-DD)', isRequired: false, validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final parsed = DateTime.tryParse(value.trim());
                  if (parsed == null) return 'Enter a date as YYYY-MM-DD.';
                  final today = DateTime.now();
                  final endOfToday = DateTime(today.year, today.month, today.day + 1);
                  return parsed.isBefore(endOfToday) ? 'Choose a future date.' : null;
                }),
                _ExternalField(instructions, 'Additional application instructions', maxLines: 3, isRequired: false),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration:
                      const InputDecoration(labelText: 'Application method'),
                  items: const [
                    DropdownMenuItem(
                        value: 'website', child: Text('Employer website')),
                    DropdownMenuItem(value: 'email', child: Text('Email')),
                  ],
                  onChanged: isSubmitting ? null : (value) => setDialogState(
                      () => method = value ?? 'website'),
                ),
                _ExternalField(
                  destination,
                  method == 'website'
                      ? 'HTTPS application URL'
                      : 'Application email',
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (method == 'website') {
                      final uri = Uri.tryParse(text);
                      return uri != null && uri.scheme == 'https' && uri.host.contains('.')
                          ? null
                          : 'Enter a valid HTTPS URL.';
                    }
                    return RegExp(r'^\S+@\S+\.\S+$').hasMatch(text)
                        ? null
                        : 'Enter a valid email address.';
                  },
                ),
                if (submitError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F0),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFFECACA)),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Icon(Icons.error_outline, color: Color(0xFFB42318), size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: SelectableText(submitError!, style: const TextStyle(color: Color(0xFFB42318), fontSize: 12, height: 1.4))),
                    ]),
                  ),
                ],
              ]),
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton.icon(
            onPressed: isSubmitting ? null : () async {
              if (!(formKey.currentState?.validate() ?? false)) return;
              final payload = <String, dynamic>{
                'title': title.text.trim(),
                'companyName': company.text.trim(),
                'location': location.text.trim(),
                'description': description.text.trim(),
                'employmentType': employment,
                'currency': currency.text.trim().toUpperCase(),
                if (salaryMin.text.trim().isNotEmpty) 'minSalary': num.tryParse(salaryMin.text.trim()),
                if (salaryMax.text.trim().isNotEmpty) 'maxSalary': num.tryParse(salaryMax.text.trim()),
                if (skills.text.trim().isNotEmpty) 'requiredSkills': skills.text.split(',').map((value) => value.trim()).where((value) => value.isNotEmpty).toList(),
                if (minExperience.text.trim().isNotEmpty) 'minYearsOfExperience': minExperience.text.trim(),
                if (education.text.trim().isNotEmpty) 'educationLevel': education.text.trim(),
                if (industry.text.trim().isNotEmpty) 'industry': industry.text.trim(),
                if (workplace.text.trim().isNotEmpty) 'workplaceType': workplace.text.trim(),
                if (deadline.text.trim().isNotEmpty) 'applicationDeadline': DateTime.tryParse(deadline.text.trim())?.toIso8601String(),
                if (instructions.text.trim().isNotEmpty) 'applicationInstructions': instructions.text.trim(),
                'applicationMethod': method,
                if (method == 'website')
                  'applicationUrl': destination.text.trim(),
                if (method == 'email')
                  'applicationEmail': destination.text.trim(),
                'status': existing?.status ?? 'published',
              };
              setDialogState(() {
                isSubmitting = true;
                submitError = null;
              });
              try {
                if (existing == null) {
                  await ref.read(adminRepositoryProvider).createExternalJob(payload);
                } else {
                  await ref.read(adminRepositoryProvider).updateExternalJob(existing.id, payload);
                }
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } catch (error) {
                if (dialogContext.mounted) {
                  setDialogState(() {
                    isSubmitting = false;
                    submitError = _friendlyError(error);
                  });
                }
              }
            },
            icon: isSubmitting
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Icon(existing == null ? Icons.publish_outlined : Icons.save_outlined),
            label: Text(isSubmitting ? (existing == null ? 'Publishing…' : 'Saving…') : (existing == null ? 'Publish listing' : 'Save changes')),
          ),
        ],
      ),
    ),
  );
  for (final controller in [title, company, location, description, destination, salaryMin, salaryMax, currency, skills, minExperience, education, industry, workplace, deadline, instructions]) {
    controller.dispose();
  }
  if (created == true) {
    ref.invalidate(adminExternalJobsProvider);
    if (context.mounted) {
      AppToast.success(context, existing == null ? 'External listing published.' : 'External listing updated.');
    }
  }
}

class _ExternalJobAdminCard extends StatelessWidget {
  const _ExternalJobAdminCard({required this.job, required this.onShare, required this.onEdit, required this.onClose, required this.onDelete});
  final AdminJobRecord job;
  final VoidCallback onShare;
  final VoidCallback onEdit;
  final VoidCallback onClose;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => _RecordCard(
    title: job.title,
    subtitle: '${job.companyName} · ${job.location}',
    leading: Icons.open_in_new,
    trailing: _StatusPill(text: job.status),
    footer: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
      const Text('Candidates apply directly to the employer.', style: TextStyle(fontSize: 12, color: BrandColors.muted)),
      TextButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined), label: const Text('Edit listing')),
      if (job.status == 'published') TextButton.icon(onPressed: onShare, icon: const Icon(Icons.share_outlined), label: const Text('Share job')),
      if (job.status == 'published') TextButton(onPressed: onClose, child: const Text('Close listing')),
      IconButton(tooltip: 'Remove listing', onPressed: onDelete, icon: const Icon(Icons.delete_outline)),
    ]),
  );
}

class AdminTicketsScreen extends ConsumerStatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  ConsumerState<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends ConsumerState<AdminTicketsScreen> {
  static const _filters = <(String, String)>[
    ('All', 'all'),
    ('Open', 'open'),
    ('In progress', 'in_progress'),
    ('Resolved', 'resolved'),
  ];

  String _status = 'all';
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final query = (page: _page, status: _status);
    final tickets = ref.watch(adminTicketsProvider(query));
    return _AdminPage(
      title: 'Tickets & complaints',
      subtitle: 'Review user reports, respond, and track resolution.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8EBF1)),
          ),
          child: Wrap(
            spacing: 9,
            runSpacing: 8,
            children: [
              for (final (label, value) in _filters)
                ChoiceChip(
                  label: Text(label),
                  selected: _status == value,
                  showCheckmark: false,
                  selectedColor: BrandColors.navy,
                  labelStyle: TextStyle(
                    color: _status == value ? Colors.white : BrandColors.navy,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  side: BorderSide(
                      color: _status == value
                          ? BrandColors.navy
                          : const Color(0xFFE8EBF1)),
                  onSelected: (_) => setState(() {
                    _status = value;
                    _page = 1;
                  }),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        tickets.when(
          loading: () => const _LoadingState(),
          error: (error, _) => _ErrorState(
            message: _friendlyError(error),
            onRetry: () => ref.invalidate(adminTicketsProvider(query)),
          ),
          data: (result) => result.items.isEmpty
              ? const _EmptyState(
                  title: 'No tickets in this view',
                  message:
                      'User complaints and support requests will appear here.',
                )
              : Column(children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('${result.total} tickets',
                        style: const TextStyle(
                            color: BrandColors.muted, fontSize: 12)),
                  ),
                  const SizedBox(height: 9),
                  for (final ticket in result.items)
                    _AdminTicketCard(
                      ticket: ticket,
                      onStatusChanged: (status) =>
                          _changeTicketStatus(ticket, status),
                      onReply: () => _replyToTicket(ticket),
                    ),
                  _PageControls(
                    page: result.page,
                    totalPages: result.totalPages,
                    onPrevious:
                        result.page > 1 ? () => setState(() => _page--) : null,
                    onNext: result.page < result.totalPages
                        ? () => setState(() => _page++)
                        : null,
                  ),
                ]),
        ),
      ]),
    );
  }

  Future<void> _changeTicketStatus(
      AdminTicketRecord ticket, String status) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .updateTicketStatus(ticket.id, status);
      ref.invalidate(adminTicketsProvider);
      if (mounted) AppToast.success(context, 'Ticket status updated.');
    } catch (error) {
      if (mounted) AppToast.error(context, _friendlyError(error));
    }
  }

  Future<void> _replyToTicket(AdminTicketRecord ticket) async {
    final controller = TextEditingController();
    final reply = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(ticket.subject),
        content: SizedBox(
          width: 520,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${ticket.requesterName} · ${ticket.requesterEmail}',
                    style: const TextStyle(
                        color: BrandColors.muted, fontSize: 12)),
                const SizedBox(height: 12),
                Text(ticket.message),
                if (ticket.replies.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  const Text('Previous replies',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  for (final item in ticket.replies)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('${item.author}: ${item.body}',
                          style: const TextStyle(fontSize: 12)),
                    ),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: controller,
                  minLines: 3,
                  maxLines: 6,
                  decoration: const InputDecoration(
                    labelText: 'Reply to user',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.pop(dialogContext, text);
            },
            child: const Text('Send reply'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reply == null || !mounted) return;
    try {
      await ref.read(adminRepositoryProvider).addTicketReply(ticket.id, reply);
      ref.invalidate(adminTicketsProvider);
      if (mounted) AppToast.success(context, 'Reply added to ticket.');
    } catch (error) {
      if (mounted) AppToast.error(context, _friendlyError(error));
    }
  }
}

class _LinkedInConnectionCard extends StatelessWidget {
  const _LinkedInConnectionCard({
    required this.status,
    required this.onConnect,
    required this.onRefresh,
  });

  final AsyncValue<AdminLinkedInStatus> status;
  final VoidCallback onConnect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4E9F0)),
        ),
        child: status.when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (error, _) => Row(children: [
            const Icon(Icons.error_outline, color: Color(0xFFB42318)),
            const SizedBox(width: 8),
            Expanded(child: Text(_friendlyError(error))),
            IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh)),
          ]),
          data: (value) {
            final configured = value.readyToConnect;
            final connectionText = value.connected
                ? 'Connected to the Pincef company Page'
                : value.expired
                    ? 'LinkedIn access expired. Reconnect the company Page.'
                    : configured
                        ? 'Connect the company Page to publish approved job promotions.'
                        : 'Company Page publishing needs backend configuration.';
            final missing = <String>[
              if (!value.appConfigured) 'LinkedIn OAuth app and callback URL',
              if (!value.organizationConfigured)
                'company Page organization URN',
              if (!value.encryptionConfigured) 'token encryption key',
            ];
            return Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.business_outlined,
                          color: BrandColors.navy),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('LinkedIn company Page',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: BrandColors.navy)),
                            const SizedBox(height: 3),
                            Text(connectionText,
                                style: const TextStyle(
                                    color: BrandColors.muted, fontSize: 12)),
                            if (missing.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text('Configure: ${missing.join(', ')}',
                                  style: const TextStyle(
                                      color: BrandColors.muted, fontSize: 11)),
                            ],
                            if (value.connected && value.expiresAt != null) ...[
                              const SizedBox(height: 3),
                              Text(
                                  'Authorization expires ${_formatDate(value.expiresAt!.toLocal().toIso8601String())}',
                                  style: const TextStyle(
                                      color: BrandColors.muted, fontSize: 11)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Wrap(spacing: 8, children: [
                  IconButton(
                    tooltip: 'Refresh LinkedIn status',
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
                  OutlinedButton.icon(
                    onPressed: configured ? onConnect : null,
                    icon: const Icon(Icons.link, size: 17),
                    label: Text(
                        value.connected ? 'Reconnect Page' : 'Connect Page'),
                  ),
                ]),
              ],
            );
          },
        ),
      );
}

class _AdminJobCard extends StatelessWidget {
  const _AdminJobCard({
    required this.job,
    required this.linkedInConnected,
    required this.isPublishing,
    required this.onPromote,
  });

  final AdminJobRecord job;
  final bool linkedInConnected;
  final bool isPublishing;
  final VoidCallback onPromote;

  @override
  Widget build(BuildContext context) => _RecordCard(
        title: job.title,
        subtitle: '${job.companyName} · ${job.location}',
        leading: Icons.work_outline,
        trailing: _StatusPill(text: job.status),
        footer: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(
                job.createdAt == null
                    ? 'Posted date unavailable'
                    : 'Posted ${_formatDate(job.createdAt!.toIso8601String())}',
                style: const TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ),
            Text('${job.applicantCount} applicants',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.navy)),
          ]),
          if (job.promoteOnLinkedIn) ...[
            const SizedBox(height: 10),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatusPill(
                    text: job.linkedInPromotionStatus == 'published'
                        ? 'LinkedIn published'
                        : job.linkedInPromotionStatus == 'publishing'
                            ? 'Publishing to LinkedIn'
                            : job.linkedInPromotionStatus == 'failed'
                                ? 'LinkedIn failed'
                                : job.linkedInPromotionStatus == 'needs_review'
                                    ? 'Check Page before retry'
                                    : 'LinkedIn requested'),
                if (job.status.toLowerCase() == 'published' &&
                    job.linkedInPromotionStatus != 'published')
                  OutlinedButton.icon(
                    onPressed:
                        linkedInConnected && !isPublishing ? onPromote : null,
                    icon: isPublishing
                        ? const SizedBox(
                            width: 15,
                            height: 15,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.campaign_outlined, size: 16),
                    label: Text(isPublishing
                        ? 'Publishing…'
                        : job.linkedInPromotionStatus == 'needs_review'
                            ? 'Retry after checking'
                            : job.linkedInPromotionStatus == 'failed'
                                ? 'Retry LinkedIn post'
                                : 'Publish on LinkedIn'),
                  ),
              ],
            ),
            if (job.linkedInPromotionError?.isNotEmpty == true)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(job.linkedInPromotionError!,
                    style: const TextStyle(
                        color: Color(0xFFB42318), fontSize: 11)),
              ),
          ],
        ]),
      );
}

class _AdminTicketCard extends StatelessWidget {
  const _AdminTicketCard({
    required this.ticket,
    required this.onStatusChanged,
    required this.onReply,
  });

  final AdminTicketRecord ticket;
  final ValueChanged<String> onStatusChanged;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) => _RecordCard(
        title: ticket.subject,
        subtitle: '${ticket.requesterName} · ${ticket.requesterEmail}',
        leading: Icons.support_agent_outlined,
        trailing: _StatusPill(text: ticket.priority),
        footer: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(ticket.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: BrandColors.muted)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text(
                  '${ticket.category} · ${ticket.status.replaceAll('_', ' ')}',
                  style: const TextStyle(
                      fontSize: 11,
                      color: BrandColors.navy,
                      fontWeight: FontWeight.w600)),
            ),
            DropdownButton<String>(
              value: const ['open', 'in_progress', 'resolved']
                      .contains(ticket.status)
                  ? ticket.status
                  : 'open',
              underline: const SizedBox.shrink(),
              isDense: true,
              items: const [
                DropdownMenuItem(value: 'open', child: Text('Open')),
                DropdownMenuItem(
                    value: 'in_progress', child: Text('In progress')),
                DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
              ],
              onChanged: (status) {
                if (status != null && status != ticket.status) {
                  onStatusChanged(status);
                }
              },
            ),
            TextButton.icon(
              onPressed: onReply,
              icon: const Icon(Icons.reply_outlined, size: 16),
              label: const Text('Reply'),
            ),
          ]),
        ]),
      );
}

class _PageControls extends StatelessWidget {
  const _PageControls({
    required this.page,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Page $page of $totalPages',
              style: const TextStyle(color: BrandColors.muted, fontSize: 12)),
          const SizedBox(width: 10),
          IconButton(
            tooltip: 'Previous page',
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Next page',
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ]),
      );
}

InputDecoration _adminSearchDecoration(String hint) => InputDecoration(
      hintText: hint,
      prefixIcon: const Icon(Icons.search),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE8EBF1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE8EBF1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: BrandColors.orange, width: 1.6),
      ),
    );

class _AdminPage extends StatelessWidget {
  const _AdminPage({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFF3F5FA),
        child: LayoutBuilder(builder: (context, constraints) {
          final horizontal = constraints.maxWidth > 850 ? 30.0 : 16.0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(horizontal, 24, horizontal, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          margin: const EdgeInsets.only(top: 3, right: 14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [BrandColors.orange, Color(0xFFFFA85C)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(15),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x24F5821F),
                                blurRadius: 12,
                                offset: Offset(0, 5),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.space_dashboard_rounded,
                              color: Colors.white, size: 23),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFEFE3),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Text('ADMIN CONSOLE',
                                    style: TextStyle(
                                        color: Color(0xFFB6530A),
                                        fontSize: 9,
                                        letterSpacing: .8,
                                        fontWeight: FontWeight.w800)),
                              ),
                              const SizedBox(height: 7),
                              Text(title,
                                  style: const TextStyle(
                                    fontSize: 27,
                                    height: 1.15,
                                    fontWeight: FontWeight.w800,
                                    color: BrandColors.navy,
                                  )),
                              const SizedBox(height: 5),
                              Text(subtitle,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      height: 1.45,
                                      color: BrandColors.muted)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    child,
                  ],
                ),
              ),
            ),
          );
        }),
      );
}

class _AdminActionCard extends StatelessWidget {
  const _AdminActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFFE8EBF1)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(19),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: BrandColors.orange, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(description,
                        style: const TextStyle(
                            color: BrandColors.muted, fontSize: 13)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_rounded,
                  size: 18, color: BrandColors.orange),
            ]),
          ),
        ),
      );
}

class _UserCard extends StatelessWidget {
  const _UserCard({
    required this.user,
    required this.isCurrentUser,
    required this.onStatusChanged,
  });

  final AdminUserRecord user;
  final bool isCurrentUser;
  final VoidCallback onStatusChanged;

  @override
  Widget build(BuildContext context) => _RecordCard(
        title: user.name,
        subtitle: user.email,
        leading: Icons.person_outline,
        trailing: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _StatusPill(text: user.isSuspended ? 'Suspended' : 'Active'),
            const SizedBox(height: 6),
            Text(user.role, style: const TextStyle(fontSize: 11)),
          ],
        ),
        footer: Row(children: [
          if (user.role.toLowerCase() == 'candidate' && user.profilePercent != null)
            Expanded(
              child: Text(
                'Profile ${user.profilePercent}%'
                '${user.missingProfileFields.isEmpty ? ' · Complete' : ' · Missing ${user.missingProfileFields.join(', ')}'}',
                style: const TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            )
          else if (user.company?.isNotEmpty == true)
            Expanded(
              child: Text('Company: ${user.company}',
                  style:
                      const TextStyle(fontSize: 12, color: BrandColors.muted)),
            )
          else
            const Spacer(),
          if (!isCurrentUser)
            TextButton.icon(
              onPressed: onStatusChanged,
              icon: Icon(
                user.isSuspended ? Icons.check_circle_outline : Icons.block,
                size: 16,
              ),
              label: Text(user.isSuspended ? 'Reactivate' : 'Suspend'),
              style: TextButton.styleFrom(
                foregroundColor: user.isSuspended
                    ? const Color(0xFF087F5B)
                    : const Color(0xFFB42318),
              ),
            ),
        ]),
      );
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({required this.subscription});

  final AdminSubscriptionRecord subscription;

  @override
  Widget build(BuildContext context) => _RecordCard(
        title: subscription.accountName,
        subtitle: [
          subscription.email,
          subscription.subscriberType,
          subscription.provider
        ].where((value) => value != null && value.isNotEmpty).join(' · '),
        leading: Icons.credit_card_outlined,
        trailing: _StatusPill(text: subscription.status),
        footer: Row(children: [
          Expanded(
            child: Text('Plan: ${subscription.plan}',
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: BrandColors.navy)),
          ),
          if (subscription.renewsAt != null)
            Flexible(
              child: Text(
                '${subscription.cancelAtPeriodEnd ? 'Ends' : 'Next billing'}: ${_formatDate(subscription.renewsAt!)}',
                textAlign: TextAlign.end,
                style: const TextStyle(fontSize: 12, color: BrandColors.muted),
              ),
            ),
        ]),
      );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.trailing,
    required this.footer,
  });

  final String title;
  final String subtitle;
  final IconData leading;
  final Widget trailing;
  final Widget footer;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EBF1)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0819284B),
                blurRadius: 16,
                offset: Offset(0, 5)),
          ],
        ),
        child: Column(children: [
          Row(children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFFFF0E8),
              radius: 23,
              child: Icon(leading, color: BrandColors.orange, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: BrandColors.navy,
                          fontWeight: FontWeight.w800,
                          fontSize: 14)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: const TextStyle(
                          color: BrandColors.muted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            trailing,
          ]),
          const Divider(height: 22),
          footer,
        ]),
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final normalized = text.toLowerCase();
    final positive = normalized == 'active' || normalized == 'trialing';
    final color = positive
        ? const Color(0xFF087F5B)
        : normalized == 'suspended' || normalized == 'canceled'
            ? const Color(0xFFB42318)
            : const Color(0xFF8A5A00);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.isEmpty
            ? 'Unknown'
            : '${text[0].toUpperCase()}${text.substring(1)}',
        style:
            TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }

}

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(32),
        child: Center(child: CircularProgressIndicator()),
      );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _MessageCard(
        icon: Icons.cloud_off_outlined,
        title: 'Could not load admin data',
        message: message,
        action: OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Retry'),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => _MessageCard(
        icon: Icons.inbox_outlined,
        title: title,
        message: message,
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE8EBF1)),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0819284B),
                blurRadius: 18,
                offset: Offset(0, 6)),
          ],
        ),
        child: Column(children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF0E8),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 27, color: BrandColors.orange),
          ),
          const SizedBox(height: 10),
          Text(title,
              style:
                  const TextStyle(
                      color: BrandColors.navy,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
          const SizedBox(height: 5),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: BrandColors.muted, fontSize: 13, height: 1.5)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ]),
      );
}

String _friendlyError(Object error) =>
    error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '').trim();

String _formatDate(String raw) {
  final date = DateTime.tryParse(raw);
  if (date == null) return raw;
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
