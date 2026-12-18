import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/brand_color.dart';
import '../../../auth/application/auth_provider.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../onboarding/application/selected_role_provider.dart';
import '../../application/job_management_provider.dart';
import '../../data/models/job_management_model.dart';

/// Public, read-only job description page intended for recipients of a share
/// link. It deliberately lives outside the authenticated app shell.
class PublicJobScreen extends ConsumerWidget {
  const PublicJobScreen({super.key, required this.jobId});

  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobAsync = ref.watch(publicJobDetailProvider(jobId));
    final user = ref.watch(authProvider).user;
    final candidate = user?.role == UserRole.candidate;
    final externalDetails = jobAsync.valueOrNull?.isExternal == true && candidate
        ? ref.watch(externalApplicationDetailsProvider(jobId))
        : null;
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: jobAsync.when(
              loading: () => const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 14),
                  Text(
                    'Loading job details. The first load can take a little longer.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: BrandColors.muted),
                  ),
                ],
              ),
              error: (error, _) {
                final message = error.toString().toLowerCase();
                final mayBeWaking = message.contains('timed out') ||
                    message.contains('could not connect') ||
                    message.contains('connection error');
                return _PublicState(
                  title: mayBeWaking ? 'Job is taking longer to load' : 'Job unavailable',
                  message: mayBeWaking
                      ? 'The service may be starting up. We tried again automatically; please try once more.'
                      : 'This job link may be invalid or no longer accepting applications.',
                  action: TextButton(
                    onPressed: () => ref.invalidate(publicJobDetailProvider(jobId)),
                    child: const Text('Try again'),
                  ),
                );
              },
              data: (job) => job.status != JobBackendStatus.published
                  ? const _PublicState(
                      title: 'Job unavailable',
                      message: 'This job is no longer accepting applications.',
                    )
                  : _PublicJobContent(
                      job: job,
                      canViewApplicationDetails: candidate,
                      externalApplicationDetails: externalDetails?.valueOrNull,
                      applicationDetailsLoading: externalDetails?.isLoading ?? false,
                      showAccountOptions: user == null,
                      onSignIn: () => context.go(Uri(
                        path: '/login',
                        queryParameters: {'returnTo': '/shared/jobs/$jobId'},
                      ).toString()),
                      onSignUp: () {
                        ref.read(selectedRoleProvider.notifier).state = UserRole.candidate;
                        context.go(Uri(
                          path: '/signup',
                          queryParameters: {'returnTo': '/shared/jobs/$jobId'},
                        ).toString());
                      },
                      onApply: () {
                        if (job.isExternal) {
                          if (!candidate) {
                            if (user == null) {
                              ref.read(selectedRoleProvider.notifier).state = UserRole.candidate;
                              context.go(Uri(
                                path: '/signup',
                                queryParameters: {'returnTo': '/shared/jobs/$jobId'},
                              ).toString());
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Sign in with a candidate account to see how to apply.')),
                              );
                            }
                            return;
                          }
                          final details = externalDetails?.valueOrNull;
                          if (details == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Application details are not available. Try again shortly.')),
                            );
                            return;
                          }
                          final method = details['externalApplyMethod']?.toString();
                          final email = details['applicationEmail']?.toString();
                          final url = details['applicationUrl']?.toString();
                          if (method == 'email' && email != null && email.isNotEmpty) {
                            launchUrl(Uri(
                              scheme: 'mailto',
                              path: email,
                              queryParameters: {'subject': 'Application: ${job.title}'},
                            ));
                          } else if (url != null && url.isNotEmpty) {
                            launchUrl(Uri.parse(url),
                                mode: LaunchMode.externalApplication);
                          }
                          return;
                        }
                        if (user?.role == UserRole.candidate) {
                          context.go('/jobs/$jobId');
                          return;
                        }
                        if (user != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                  'Sign in with a candidate account to apply.'),
                            ),
                          );
                          return;
                        }
                        ref.read(selectedRoleProvider.notifier).state =
                            UserRole.candidate;
                        context.go(Uri(
                          path: '/signup',
                          queryParameters: {
                            'returnTo': '/shared/jobs/$jobId',
                          },
                        ).toString());
                      },
                      applyLabel: job.isExternal
                          ? !candidate
                              ? 'Sign up to see how to apply'
                              : externalDetails?.isLoading == true
                                  ? 'Loading application details…'
                                  : externalDetails?.valueOrNull?['externalApplyMethod'] == 'email'
                                      ? 'Apply by email'
                                      : 'Apply on employer website'
                          : user == null
                          ? 'Click to apply'
                          : user.role == UserRole.candidate
                              ? 'Continue to apply'
                              : 'Candidate account required',
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PublicState extends StatelessWidget {
  const _PublicState({required this.title, required this.message, this.action});

  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.work_outline, size: 36, color: BrandColors.muted),
          const SizedBox(height: 14),
          Text(title,
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: BrandColors.navy)),
          const SizedBox(height: 8),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: BrandColors.muted)),
          if (action != null) action!,
        ]),
      );
}

class _PublicJobContent extends StatelessWidget {
  const _PublicJobContent({
    required this.job,
    required this.onApply,
    required this.applyLabel,
    required this.canViewApplicationDetails,
    this.externalApplicationDetails,
    this.applicationDetailsLoading = false,
    this.showAccountOptions = false,
    this.onSignIn,
    this.onSignUp,
  });

  final JobDetail job;
  final VoidCallback onApply;
  final String applyLabel;
  final bool canViewApplicationDetails;
  final Map<String, dynamic>? externalApplicationDetails;
  final bool applicationDetailsLoading;
  final bool showAccountOptions;
  final VoidCallback? onSignIn;
  final VoidCallback? onSignUp;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final compact = constraints.maxWidth < 600;
      final contentWidth = (constraints.maxWidth - (compact ? 28 : 48))
          .clamp(0, 1072)
          .toDouble();
      final columns = contentWidth >= 800 ? 2 : 1;
      final cardWidth = (contentWidth - (columns - 1) * 14) / columns;
      final detailCards = <Widget>[];
      if (job.responsibilities.isNotEmpty) {
        detailCards.add(SizedBox(
            width: cardWidth,
            child: _Card(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const _SectionTitle('Responsibilities'),
                  const SizedBox(height: 12),
                  for (final item in job.responsibilities) _Bullet(text: item),
                ]))));
      }
      if (job.requiredSkills.isNotEmpty ||
          (job.minYearsOfExperience?.isNotEmpty ?? false) ||
          job.educationLevelLabel != null ||
          job.requiresManagementExperience) {
        detailCards.add(SizedBox(
            width: cardWidth,
            child: _Card(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const _SectionTitle('Skills and requirements'),
                  if (job.requiredSkills.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      for (final skill in job.requiredSkills)
                        Chip(
                          label: Text(skill),
                          backgroundColor: const Color(0xFFF3F5F8),
                          side: BorderSide.none,
                          visualDensity: VisualDensity.compact,
                        ),
                    ]),
                  ],
                  if (job.minYearsOfExperience != null ||
                      job.educationLevelLabel != null ||
                      job.requiresManagementExperience) ...[
                    const SizedBox(height: 10),
                    if (job.minYearsOfExperience?.isNotEmpty ?? false)
                      _Bullet(text: '${job.minYearsOfExperience} experience'),
                    if (job.educationLevelLabel != null)
                      _Bullet(
                          text:
                              'Education: ${job.educationLevelLabel}${job.fieldOfStudy?.isNotEmpty ?? false ? ' · ${job.fieldOfStudy}' : ''}'),
                    if (job.requiresManagementExperience)
                      const _Bullet(text: 'Management experience required'),
                  ],
                ]))));
      }
      if (job.benefits.isNotEmpty) {
        detailCards.add(SizedBox(
            width: cardWidth,
            child: _Card(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const _SectionTitle('Benefits'),
                  const SizedBox(height: 12),
                  for (final item in job.benefits) _Bullet(text: item),
                ]))));
      }
      if (job.companyOverview?.trim().isNotEmpty ?? false) {
        detailCards.add(SizedBox(
            width: cardWidth,
            child: _Card(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  const _SectionTitle('About the company'),
                  const SizedBox(height: 12),
                  Text(job.companyOverview!,
                      style: const TextStyle(
                          fontSize: 14, color: BrandColors.muted, height: 1.7)),
                ]))));
      }

      return SingleChildScrollView(
        padding: EdgeInsets.all(compact ? 14 : 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'lib/assets/images/logo.jpeg',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 48,
                      height: 48,
                      color: const Color(0xFFFFF0DE),
                      child: const Icon(Icons.work_outline,
                          color: BrandColors.orange),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('PINCEF TALENTBRIDGE',
                        style: TextStyle(
                            color: BrandColors.navy,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            letterSpacing: .3)),
                    SizedBox(height: 3),
                    Text('Smarter hiring starts here',
                        style: TextStyle(
                            color: BrandColors.muted,
                            fontWeight: FontWeight.w500,
                            fontSize: 11)),
                  ],
                ),
              ]),
              const SizedBox(height: 18),
              _Card(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text(job.title,
                        style: const TextStyle(
                            fontSize: 26,
                            height: 1.15,
                            fontWeight: FontWeight.w800,
                            color: BrandColors.navy)),
                    const SizedBox(height: 8),
                    Text(job.companyName,
                        style: const TextStyle(
                            fontSize: 16,
                            color: BrandColors.muted,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 18),
                    LayoutBuilder(builder: (context, box) {
                      final facts = <(IconData, String, String)>[
                        (Icons.location_on_outlined, 'Location', job.location),
                        (
                          Icons.schedule_outlined,
                          'Employment',
                          job.employmentTypeLabel
                        ),
                        if (job.workplaceType != null)
                          (
                            Icons.laptop_mac_outlined,
                            'Work arrangement',
                            _workplace(job.workplaceType!)
                          ),
                        if (job.salaryRangeLabel != null)
                          (
                            Icons.payments_outlined,
                            'Compensation',
                            job.salaryRangeLabel!
                          ),
                        if (job.industry?.isNotEmpty ?? false)
                          (Icons.domain_outlined, 'Industry', job.industry!),
                      ];
                      final count = box.maxWidth >= 760
                          ? 3
                          : box.maxWidth >= 430
                              ? 2
                              : 1;
                      final width = (box.maxWidth - (count - 1) * 10) / count;
                      return Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final fact in facts)
                          SizedBox(
                              width: width,
                              child: _PublicFactTile(
                                  icon: fact.$1,
                                  label: fact.$2,
                                  value: fact.$3)),
                      ]);
                    }),
                  ])),
              const SizedBox(height: 16),
              _Card(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const _SectionTitle('About the role'),
                    const SizedBox(height: 12),
                    Text(
                        job.description.isEmpty
                            ? 'No description provided.'
                            : job.description,
                        style: const TextStyle(
                            fontSize: 14,
                            color: BrandColors.muted,
                            height: 1.7)),
                  ])),
              if (job.isExternal) ...[
                const SizedBox(height: 14),
                _Card(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const _SectionTitle('How to apply'),
                  const SizedBox(height: 10),
                  if (!canViewApplicationDetails) ...[
                    const Text(
                      'Sign up as a candidate to see the application instructions and the employer’s application email or link.',
                      style: TextStyle(fontSize: 14, color: BrandColors.muted, height: 1.6),
                    ),
                    if (showAccountOptions && onSignUp != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: onSignUp,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Create candidate account'),
                      ),
                      TextButton(onPressed: onSignIn, child: const Text('Already have an account? Sign in')),
                    ],
                    if (!showAccountOptions)
                      const Text('Sign in with a candidate account to view application details.', style: TextStyle(color: BrandColors.muted)),
                  ] else if (applicationDetailsLoading) ...[
                    const Text('Loading application details…', style: TextStyle(color: BrandColors.muted)),
                  ] else if (externalApplicationDetails != null) ...[
                    Text(
                      (externalApplicationDetails!['applicationInstructions'] ?? '').toString().trim().isNotEmpty
                          ? externalApplicationDetails!['applicationInstructions'].toString().trim()
                          : externalApplicationDetails!['externalApplyMethod'] == 'email'
                              ? 'Send your application directly to the employer using the email address below.'
                              : 'Apply directly on the employer’s website using the link below.',
                      style: const TextStyle(fontSize: 14, color: BrandColors.muted, height: 1.6),
                    ),
                    const SizedBox(height: 8),
                    if (externalApplicationDetails!['externalApplyMethod'] == 'email')
                      SelectableText((externalApplicationDetails!['applicationEmail'] ?? '').toString(), style: const TextStyle(color: BrandColors.orange, fontWeight: FontWeight.w700))
                    else
                      SelectableText((externalApplicationDetails!['applicationUrl'] ?? '').toString(), style: const TextStyle(color: BrandColors.orange, fontWeight: FontWeight.w700)),
                  ] else ...[
                    const Text('Application details could not be loaded. Please reload this page.', style: TextStyle(color: BrandColors.muted)),
                  ],
                ])),
              ],
              if (detailCards.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(spacing: 14, runSpacing: 14, children: detailCards),
              ],
              const SizedBox(height: 16),
              Center(child: Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  TextButton.icon(
                    onPressed: onApply,
                    icon: const Icon(Icons.send_outlined, size: 17),
                    label: Text(applyLabel),
                  ),
                  if (showAccountOptions && !job.isExternal) ...[
                    const Text('or', style: TextStyle(color: BrandColors.muted, fontSize: 12)),
                    TextButton(onPressed: onSignIn, child: const Text('Sign in')),
                    OutlinedButton(onPressed: onSignUp, child: const Text('Create account')),
                  ],
                ],
              )),
            ]),
          ),
        ),
      );
    });
  }

  static String _workplace(String value) => switch (value) {
        'remote' => 'Remote',
        'hybrid' => 'Hybrid',
        'on_site' => 'On-site',
        _ => value,
      };
}

class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BrandColors.border),
        ),
        child: child,
      );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: const TextStyle(
          fontSize: 16, fontWeight: FontWeight.w800, color: BrandColors.navy));
}

class _PublicFactTile extends StatelessWidget {
  const _PublicFactTile(
      {required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 76),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BrandColors.border),
        ),
        child: Row(children: [
          Icon(icon, size: 18, color: BrandColors.orange),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 9,
                          letterSpacing: .5,
                          fontWeight: FontWeight.w800,
                          color: BrandColors.muted)),
                  const SizedBox(height: 3),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: BrandColors.navy)),
                ]),
          ),
        ]),
      );
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('•  ',
              style: TextStyle(color: BrandColors.orange, fontSize: 16)),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      color: BrandColors.muted, fontSize: 13.5, height: 1.5))),
        ]),
      );
}
