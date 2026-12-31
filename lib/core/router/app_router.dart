import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talentbridge/features/auth/data/models/user_model.dart';
import 'package:talentbridge/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:talentbridge/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:talentbridge/features/auth/presentation/screens/oauth_callback_screen.dart';
import 'package:talentbridge/features/candidate_dashboard/presentation/candidate_dashboard_screen.dart';
import 'package:talentbridge/features/onboarding/presentation/screens/candidate_profile_setup_screen.dart';
import 'package:talentbridge/features/onboarding/presentation/screens/profile_setup_complete_screen.dart';
import 'package:talentbridge/features/onboarding/presentation/screens/recruiter_profile_setup_screen.dart';
import 'package:talentbridge/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:talentbridge/features/recruiter_dashboard/presentation/screens/recruiter_dashboard_screen.dart';
import 'package:talentbridge/features/notifications/presentation/notification_center_screen.dart';
import 'package:talentbridge/features/hiring_pipeline/presentation/hiring_pipeline_screen.dart';
import 'package:talentbridge/features/interviews/presentation/interview_calendar_screen.dart';
import 'package:talentbridge/features/interviews/presentation/candidate_interviews_screen.dart';
import 'package:talentbridge/features/interviews/presentation/guest_interview_entry_screen.dart';
import 'package:talentbridge/features/jobs/presentation/screens/my_applications_screen.dart';
import 'package:talentbridge/features/recruiter_dashboard/presentation/screens/recruitment_report_screen.dart';
import 'package:talentbridge/features/support/presentation/support_center_screen.dart';
import 'package:talentbridge/features/messages/presentation/screens/email_templates_screen.dart';
import '../../features/auth/application/auth_provider.dart';
import '../../features/auth/presentation/screens/verify_email_screen.dart' as email_verification;
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/onboarding/presentation/screens/shared/signup_screen.dart';
import '../../features/jobs/presentation/screens/job_management_screen.dart';
import '../../features/jobs/presentation/screens/post_job_screen.dart';
import '../../features/jobs/presentation/screens/browse_jobs_screen.dart';
import '../../features/jobs/presentation/screens/job_details_screen.dart';
import '../../features/jobs/presentation/screens/public_job_screen.dart';
import '../../features/jobs/presentation/screens/job_candidates_screen.dart';
import '../../features/jobs/presentation/screens/candidate_profile_preview_screen.dart';
import '../../features/jobs/presentation/screens/candidate_ai_review_screen.dart';
import '../../features/jobs/data/models/candidate_ranking_model.dart';
import '../../features/jobs/presentation/screens/ai_candidate_ranking_screen.dart';
import '../../features/jobs/presentation/screens/candidate_comparison_jobs_screen.dart';
import '../../features/jobs/presentation/screens/candidate_comparison_detail_screen.dart';
import '../../features/jobs/data/models/application_model.dart';
import '../../features/onboarding/presentation/screens/role_selection_screen.dart';
import '../../features/profile/presentation/screens/recruiter_profile_screen.dart';
import '../../features/setting/presentation/screens/settings_screen.dart';
import '../../features/setting/presentation/screens/team_invite_accept_screen.dart';
import '../../features/payments/presentation/screens/payment_screen.dart';
import '../../features/messages/presentation/screens/messages_screen.dart';
import '../../features/messages/presentation/screens/candidate_messages_screen.dart';
import '../../features/admin/presentation/admin_console_screens.dart';
import '../../features/assessment/presentation/assessment_list_screen.dart';
import '../../features/assessment/presentation/assessment_create_screen.dart';
import '../../features/assessment/presentation/candidate_assessments_screen.dart';
import '../../features/assessment/presentation/candidate_assessment_session_screen.dart';
import '../widgets/app_shell_route.dart';
import 'return_destination.dart';
import '../analytics/tracking_service.dart';

const _publicRoutes = {
  '/welcome',
  '/forgot-password',
  '/reset-password',
  '/login',
  '/verify-email',
  '/choose-role',
  '/signup',
  '/auth/callback',
};

const _authEntryRoutes = {
  '/welcome',
  '/forgot-password',
  '/login',
  '/verify-email',
  '/choose-role',
  '/signup',
};

bool _isPublicRoute(String location) =>
    _publicRoutes.contains(location) ||
    location.startsWith('/shared/jobs/') ||
    location == '/interview-guest';

/// These routes are valid immediately after registration. Keeping `/signup`
/// here prevents the auth-state refresh from redirecting to the dashboard
/// before SignUpScreen can navigate to the appropriate setup screen.
const _postSignupRoutes = {
  '/signup',
  '/recruiter-company-setup',
  '/candidate-profile-setup',
  '/profile-setup-complete',
};

bool _isRecruiter(AuthState authState) {
  return authState.user?.role == UserRole.recruiter;
}

bool _isAdmin(AuthState authState) => authState.user?.role == UserRole.admin;

String? _safeTeamInviteDestination(String? value) {
  if (value == null) return null;
  final uri = Uri.tryParse(value);
  if (uri?.path == '/team/accept' &&
      RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(uri?.queryParameters['token'] ?? '')) {
    return uri.toString();
  }
  return null;
}

/// Bridges a Riverpod StateNotifier's stream to something go_router's
/// `refreshListenable` understands, so GoRouter re-runs `redirect` whenever
/// auth state changes — WITHOUT rebuilding the GoRouter object itself.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// IMPORTANT: this Provider intentionally does NOT `ref.watch(authProvider)`
/// at the top level. Doing that was the actual bug — it recreated the
/// entire GoRouter (and every closure baked into its routes) on every auth
/// change, which raced against navigation calls like context.go('/dashboard')
/// that fire immediately after login/signup. The GoRouter below is built
/// ONCE. `redirect` and any role-dependent `builder` call ref.read(...)
/// fresh, every time they're actually invoked, so they can never be stale —
/// and `refreshListenable` tells GoRouter to re-run `redirect` on auth
/// changes without touching the router object itself.
final routerProvider = Provider<GoRouter>((ref) {
  final checkoutReturn = paymentCheckoutDestination(Uri.base);
  var handledCheckoutReturn = false;
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable:
        GoRouterRefreshStream(ref.watch(authProvider.notifier).stream),
    redirect: (context, state) {
      final authState = ref.read(authProvider); // fresh every call, never stale
      final legacySharedJob = legacySharedJobDestination(Uri.base);
      if (legacySharedJob != null && state.matchedLocation != legacySharedJob) {
        return legacySharedJob;
      }
      // Keep the current URL while saved credentials are being restored.
      // TalentBridgeApp displays a loading/retry surface until this resolves.
      if (authState.isRestoringSession || authState.sessionRestoreFailed) {
        return null;
      }
      if (state.matchedLocation == '/reset-password') return null;
      if (authState.isVerifyingEmail) {
        if (state.matchedLocation == '/login' ||
            state.matchedLocation == '/verify-email') {
          return null;
        }
        return Uri(
          path: '/verify-email',
          queryParameters: {
            if (authState.verificationEmail != null)
              'email': authState.verificationEmail!,
            'onboarding': 'true',
          },
        ).toString();
      }
      final isLoggedIn = authState.isAuthenticated;
      if (isLoggedIn && checkoutReturn != null && !handledCheckoutReturn) {
        handledCheckoutReturn = true;
        if (state.uri.toString() != checkoutReturn) return checkoutReturn;
      }
      final isPublicRoute = _isPublicRoute(state.matchedLocation);

      // The logout-success dialog intentionally remains over the current
      // workspace until its user chooses a destination.
      if (!isLoggedIn && !isPublicRoute && !authState.hasJustLoggedOut) {
        if (state.matchedLocation == '/team/accept') {
          return Uri(path: '/login', queryParameters: {'returnTo': state.uri.toString()}).toString();
        }
        return '/login';
      }
      // New accounts are authenticated immediately after sign-up, but must
      // still be allowed through their role-specific setup. The setup screens
      // provide the explicit "Skip for now" path to /dashboard.
      if (isLoggedIn &&
          _authEntryRoutes.contains(state.matchedLocation) &&
          !_postSignupRoutes.contains(state.matchedLocation)) {
        final returnTo = safeSharedJobDestination(state.uri.queryParameters['returnTo']) ??
            _safeTeamInviteDestination(state.uri.queryParameters['returnTo']);
        if (returnTo != null) return returnTo;
        return '/dashboard';
      }

      final location = state.matchedLocation;
      // Bearer-link interview guests must work even when a different user is
      // signed in in this browser; guest access is independently validated by
      // the narrowly scoped interview API.
      if (location == '/interview-guest') return null;
      if (isLoggedIn &&
          authState.user?.needsCompanySetup == true &&
          location != '/dashboard' &&
          location != '/recruiter-company-setup' &&
          location != '/notification' &&
          location != '/support' &&
          location != '/settings') {
        return '/dashboard';
      }
      if (isLoggedIn && location.startsWith('/admin') && !_isAdmin(authState)) {
        return '/dashboard';
      }
      if (isLoggedIn && _isAdmin(authState)) {
        if (location == '/dashboard') return '/admin';
        if (!location.startsWith('/admin') &&
            location != '/notification' &&
            location != '/support' &&
            location != '/settings') {
          return '/admin';
        }
      }

      return null;
    },
    routes: [
      GoRoute(
          path: '/welcome', builder: (context, state) => const WelcomeScreen()),
      GoRoute(
          path: '/choose-role',
          builder: (context, state) => const RoleSelectionScreen()),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          initialEmail: state.uri.queryParameters['email'],
          returnTo: state.uri.queryParameters['returnTo'],
          onboarding: state.uri.queryParameters['onboarding'] == 'true',
          emailVerified: state.uri.queryParameters['verified'] == 'true',
        ),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) => email_verification.VerifyEmailScreen(
          email: state.uri.queryParameters['email'],
          token: state.uri.queryParameters['token'],
          returnTo: state.uri.queryParameters['returnTo'],
          onboarding: state.uri.queryParameters['onboarding'] == 'true',
          verified: state.uri.queryParameters['verified'] == 'true',
        ),
      ),
      GoRoute(
          path: '/forgot-password',
          builder: (context, state) => const ForgotPasswordScreen()),
      GoRoute(
        path: '/reset-password',
        builder: (context, state) => ResetPasswordScreen(
          token: state.uri.queryParameters['token'] ?? '',
        ),
      ),
      GoRoute(
        path: '/team/accept',
        builder: (context, state) => TeamInviteAcceptScreen(
          token: state.uri.queryParameters['token'] ?? '',
        ),
      ),
      GoRoute(
        path: '/auth/callback',
        builder: (context, state) => OAuthCallbackScreen(
          code: state.uri.queryParameters['code'],
          returnTo: state.uri.queryParameters['returnTo'],
          error: state.uri.queryParameters['status'] == 'error'
              ? state.uri.queryParameters['reason'] ?? 'authentication_failed'
              : null,
        ),
      ),
      GoRoute(
        path: '/signup',
        builder: (context, state) => SignUpScreen(
          returnTo: state.uri.queryParameters['returnTo'],
        ),
      ),
      GoRoute(
        path: '/shared/jobs/:jobId',
        builder: (context, state) => PublicJobScreen(
          jobId: state.pathParameters['jobId']!,
        ),
      ),
      GoRoute(
        path: '/interview-guest',
        builder: (context, state) => GuestInterviewEntryScreen(
          token: state.uri.queryParameters['token'],
        ),
      ),
      GoRoute(
          path: '/recruiter-company-setup',
          builder: (context, state) => const RecruiterProfileSetupScreen()),
      GoRoute(
        path: '/candidate-profile-setup',
        builder: (context, state) => CandidateProfileSetupScreen(
          returnTo: state.uri.queryParameters['returnTo'],
        ),
      ),
      GoRoute(
        path: '/profile-setup-complete',
        builder: (context, state) => const ProfileSetupCompleteScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShellRoute(state: state, child: child),
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, state) => const AdminOverviewScreen(),
          ),
          GoRoute(
            path: '/admin/users',
            builder: (context, state) => const AdminUsersScreen(),
          ),
          GoRoute(
            path: '/admin/tracking',
            builder: (context, state) => const AdminTrackingScreen(),
          ),
          GoRoute(
            path: '/admin/ai-usage',
            builder: (context, state) => const AdminAiUsageScreen(),
          ),
          GoRoute(
            path: '/admin/jobs',
            builder: (context, state) => const AdminJobsScreen(),
          ),
          GoRoute(
            path: '/admin/subscriptions',
            builder: (context, state) => const AdminSubscriptionsScreen(),
          ),
          GoRoute(
            path: '/dashboard',
            builder: (context, state) {
              final authState =
                  ref.read(authProvider); // fresh every call, never stale
              // print(
              //     'Role check in /dashboard builder: ${_isRecruiter(authState) ? 'recruiter' : 'candidate'}');
              return _isRecruiter(authState)
                  ? RecruiterDashboardScreen(
                      key: ValueKey('recruiter-dashboard-${authState.user?.id}'),
                    )
                  : CandidateDashboardScreen(
                      key: ValueKey('candidate-dashboard-${authState.user?.id}'),
                    );
            },
          ),
          GoRoute(
            path: '/jobs',
            builder: (context, state) {
              final authState =
                  ref.read(authProvider); // fresh every call, never stale
              // kCandidateNavItems' "Browse Jobs" and kRecruiterNavItems'
              // "Jobs Management" both point at this same path (see
              // app_shell.dart) — split here the same way /dashboard does,
              // rather than adding a second route.
              return _isRecruiter(authState)
                  ? const JobManagementScreen()
                  : const BrowseJobsScreen();
            },
          ),
          GoRoute(
            path: '/competency-assessments',
            builder: (context, state) => AssessmentListScreen(
              jobId: state.uri.queryParameters['jobId'],
            ),
            routes: [
              GoRoute(
                  path: 'new',
                  builder: (context, state) => AssessmentCreateScreen(
                        initialJobId: state.uri.queryParameters['jobId'],
                        initialPipelineId:
                            state.uri.queryParameters['pipelineId'],
                        initialPipelineTier:
                            state.uri.queryParameters['pipelineTier'],
                      )),
              GoRoute(
                  path: ':testId',
                  builder: (context, state) => AssessmentDetailsScreen(
                      testId: state.pathParameters['testId']!),
                  routes: [
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) => AssessmentCreateScreen(
                        testId: state.pathParameters['testId']!,
                      ),
                    ),
                  ]),
            ],
          ),
          GoRoute(
              path: '/my-assessments',
              builder: (context, state) => const CandidateAssessmentsScreen()),
          GoRoute(
              path: '/assessments/:assessmentId',
              builder: (context, state) => CandidateAssessmentSessionScreen(
                  assessmentId: state.pathParameters['assessmentId']!)),
          GoRoute(
              path: '/jobs/new',
              builder: (context, state) => const PostJobScreen()),
          GoRoute(
            path: '/jobs/:jobId',
            builder: (context, state) =>
                JobDetailScreen(jobId: state.pathParameters['jobId']!),
          ),
          GoRoute(
            path: '/jobs/:jobId/candidates',
            builder: (context, state) => JobCandidatesScreen(
              jobId: state.pathParameters['jobId']!,
              keepCandidatesVisible:
                  state.uri.queryParameters['showCandidates'] == 'true',
            ),
            routes: [
              GoRoute(
                path: ':candidateId',
                builder: (context, state) => CandidateProfilePreviewScreen(
                  jobId: state.pathParameters['jobId']!,
                  candidateId: state.pathParameters['candidateId']!,
                  // Passed by job_candidates_screen.dart via `extra` — see
                  // that screen's onViewProfile. Null on a direct/deep
                  // link, which CandidateProfilePreviewScreen already
                  // handles gracefully.
                  applicant: state.extra is JobApplicantSummary
                      ? state.extra as JobApplicantSummary
                      : null,
                ),
                routes: [
                  GoRoute(
                    path: 'ai-match',
                    builder: (context, state) => CandidateAiReviewScreen(
                      jobId: state.pathParameters['jobId']!,
                      candidateId: state.pathParameters['candidateId']!,
                      view: CandidateAiReviewView.match,
                      rankingEntry: state.extra is CandidateRankingEntry
                          ? state.extra as CandidateRankingEntry
                          : null,
                    ),
                  ),
                  GoRoute(
                    path: 'cv-parsing',
                    builder: (context, state) => CandidateAiReviewScreen(
                      jobId: state.pathParameters['jobId']!,
                      candidateId: state.pathParameters['candidateId']!,
                      view: CandidateAiReviewView.parsing,
                      rankingEntry: state.extra is CandidateRankingEntry
                          ? state.extra as CandidateRankingEntry
                          : null,
                    ),
                  ),
                  GoRoute(
                    path: 'summary',
                    builder: (context, state) => CandidateAiReviewScreen(
                      jobId: state.pathParameters['jobId']!,
                      candidateId: state.pathParameters['candidateId']!,
                      view: CandidateAiReviewView.summary,
                      rankingEntry: state.extra is CandidateRankingEntry
                          ? state.extra as CandidateRankingEntry
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: '/jobs/:jobId/candidate-ranking',
            builder: (context, state) {
              final origin = state.extra is Map
                  ? Map<String, dynamic>.from(state.extra as Map)
                  : const <String, dynamic>{};
              return AiCandidateRankingScreen(
                jobId: state.pathParameters['jobId']!,
                originRoute: origin['originRoute'] as String? ?? '/jobs',
                originLabel: origin['originLabel'] as String? ?? 'Jobs',
              );
            },
          ),
          GoRoute(
            path: '/candidate-comparison',
            builder: (context, state) => const CandidateComparisonJobsScreen(),
          ),
          GoRoute(
            path: '/candidate-comparison/:jobId',
            builder: (context, state) => CandidateComparisonDetailScreen(
              jobId: state.pathParameters['jobId']!,
            ),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const RecruiterProfileScreen(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const RecruitmentReportScreen(),
          ),
          GoRoute(
            path: '/support',
            builder: (context, state) => const SupportCenterScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/payments',
            builder: (context, state) => PaymentScreen(
              checkoutResult: state.uri.queryParameters['checkout'],
              checkoutPlanId: state.uri.queryParameters['planId'],
              checkoutReference: state.uri.queryParameters['reference'] ??
                  state.uri.queryParameters['trxref'],
            ),
          ),
          GoRoute(
            path: '/hiring-pipelines',
            builder: (context, state) => const HiringPipelineScreen(),
          ),
          GoRoute(
            path: '/interviews',
            builder: (context, state) => _isRecruiter(ref.read(authProvider))
                ? const InterviewCalendarScreen()
                : const CandidateInterviewsScreen(),
          ),
          GoRoute(
            path: '/my-applications',
            builder: (context, state) => const MyApplicationsScreen(),
          ),
          GoRoute(
            path: '/messages',
            builder: (context, state) => _isRecruiter(ref.read(authProvider))
                ? const MessagesScreen()
                : const CandidateMessagesScreen(),
          ),
          GoRoute(
            path: '/email-templates',
            builder: (context, state) => const EmailTemplatesScreen(),
          ),
          GoRoute(
            path: '/notification',
            builder: (context, state) => const NotificationCenterScreen(),
          ),
        ],
      ),
      // TODO: add routes per feature as they're built:
      //   /candidate-profile   (CV upload, parsed profile view)
      //   /applications        (candidate's own applications)
      //   /recruiter/jobs      (post/manage jobs, mirrors GET /api/jobs/mine)
      //   /recruiter/company   (company setup — gate recruiter actions on this)
      //   /competency-tests    (create/manage tests)
      //   /assessments/:id     (candidate takes assessment; recruiter views results)
      //   /reports/:jobId      (recruitment report)
    ],
  );
  var lastTrackedSurface = '';
  void recordCurrentRoute() {
    final surface = router.routerDelegate.currentConfiguration.uri.path;
    if (surface.isEmpty || surface == lastTrackedSurface) return;
    lastTrackedSurface = surface;
    ref.read(trackingServiceProvider).track(
      event: 'screen.view',
      category: 'navigation',
      surface: surface,
    );
  }
  router.routerDelegate.addListener(recordCurrentRoute);
  recordCurrentRoute();
  ref.onDispose(() {
    router.routerDelegate.removeListener(recordCurrentRoute);
    router.dispose();
  });
  return router;
});
