import 'package:flutter/material.dart';
import 'package:talentbridge/core/theme/brand_color.dart';
import 'package:talentbridge/features/auth/data/models/user_model.dart';

class FirstRunTutorialDialog extends StatefulWidget {
  const FirstRunTutorialDialog({
    super.key,
    required this.role,
    required this.onComplete,
    required this.onVisitPage,
    this.initialStep = 0,
  });

  final UserRole role;
  final Future<void> Function() onComplete;
  final void Function(String route, int stepIndex) onVisitPage;
  final int initialStep;

  @override
  State<FirstRunTutorialDialog> createState() => _FirstRunTutorialDialogState();
}

class _FirstRunTutorialDialogState extends State<FirstRunTutorialDialog> {
  late int _stepIndex;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _stepIndex = widget.initialStep.clamp(0, _steps.length - 1).toInt();
  }

  List<_TutorialStep> get _steps => widget.role == UserRole.recruiter
      ? const [
          _TutorialStep(
            icon: Icons.apartment_rounded,
            title: 'Set up your workspace',
            description:
                'Add your company details first. That gives candidates clear context and keeps jobs, teammates, and hiring activity together.',
            tip: 'You can invite teammates when your plan includes team seats.',
            route: '/recruiter-company-setup',
            pageLabel: 'company setup',
          ),
          _TutorialStep(
            icon: Icons.post_add_rounded,
            title: 'Create a job that fits your process',
            description:
                'Add the role, requirements, and application deadline. Choose your hiring workflow and set how many candidates should move to each step.',
            tip: 'You can keep a job as a draft and publish it when it is ready.',
            route: '/jobs/new',
            pageLabel: 'job creation',
          ),
          _TutorialStep(
            icon: Icons.groups_2_rounded,
            title: 'Review applicants in one place',
            description:
                'Open a job to review applications, CVs, summaries, assessment results, and candidate comparisons as those results become available.',
            tip:
                'If you have not published a job yet, create one first. Applicants and assessment results appear as candidates apply and complete each step.',
            route: '/jobs',
            pageLabel: 'your jobs',
          ),
          _TutorialStep(
            icon: Icons.event_available_rounded,
            title: 'Move the right people forward',
            description:
                'Message candidates, schedule interviews, and send an offer when you are ready. Their application status keeps the team up to date.',
            tip:
                'This page fills in when interviews are scheduled. You stay in control of interview and offer decisions.',
            route: '/interviews',
            pageLabel: 'interview schedule',
          ),
        ]
      : const [
          _TutorialStep(
            icon: Icons.person_search_rounded,
            title: 'Build a profile recruiters can understand',
            description:
                'Add your experience and skills, then upload a current CV so your profile is ready when you apply.',
            tip: 'You can update your profile and CV later.',
            route: '/candidate-profile-setup',
            pageLabel: 'profile setup',
          ),
          _TutorialStep(
            icon: Icons.work_outline_rounded,
            title: 'Find roles that fit you',
            description:
                'Browse jobs, use search and filters, and open a listing to see its requirements and application instructions.',
            tip: 'Some employers accept applications on their own website or by email.',
            route: '/jobs',
            pageLabel: 'job search',
          ),
          _TutorialStep(
            icon: Icons.assignment_turned_in_outlined,
            title: 'Keep track of applications',
            description:
                'Your applications area shows the in-app jobs you have applied to and their latest status. Assessment invitations appear there too.',
            tip:
                'No in-app applications yet? This list stays empty until you apply. External applications are handled by the employer.',
            route: '/my-applications',
            pageLabel: 'applications',
          ),
          _TutorialStep(
            icon: Icons.assignment_turned_in_outlined,
            title: 'Complete your assessments',
            description:
                'Open an assessment invitation, read the instructions, and submit your answers before the deadline.',
            tip:
                'Assessments appear here after a recruiter invites you. Check messages and interviews for other updates.',
            route: '/my-assessments',
            pageLabel: 'assessments',
          ),
          _TutorialStep(
            icon: Icons.forum_outlined,
            title: 'Stay ready for the next step',
            description:
                'Check your messages and interview schedule for updates from recruiters. Respond to invitations and attend interviews at the scheduled time.',
            tip: 'Turn on notifications so you do not miss an update.',
            route: '/messages',
            pageLabel: 'messages',
          ),
        ];

  Future<void> _finish() async {
    if (_isSaving) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onComplete();
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = 'Could not save this yet. Check your connection and try again.';
      });
    }
  }

  void _visitPage(_TutorialStep step) {
    final route = step.route;
    if (route == null) return;
    Navigator.of(context).pop();
    widget.onVisitPage(route, _stepIndex);
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    final step = steps[_stepIndex];
    final compact = MediaQuery.sizeOf(context).width < 520;
    final backButton = _stepIndex > 0
        ? OutlinedButton(
            onPressed: _isSaving
                ? null
                : () => setState(() {
                      _stepIndex--;
                      _error = null;
                    }),
            child: const Text('Back'),
          )
        : null;
    final nextButton = FilledButton.icon(
      onPressed: _isSaving
          ? null
          : _stepIndex == steps.length - 1
              ? _finish
              : () => setState(() {
                    _stepIndex++;
                    _error = null;
                  }),
      style: FilledButton.styleFrom(
        backgroundColor: BrandColors.orange,
        foregroundColor: Colors.white,
        minimumSize: const Size(112, 46),
      ),
      icon: _isSaving
          ? const SizedBox.square(
              dimension: 15,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white))
          : Icon(_stepIndex == steps.length - 1
              ? Icons.check_rounded
              : Icons.arrow_forward_rounded),
      label: Text(_isSaving
          ? 'Saving…'
          : _stepIndex == steps.length - 1
              ? 'Finish'
              : 'Next'),
    );

    return PopScope(
      canPop: false,
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 28,
          vertical: 20,
        ),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 570,
            maxHeight: MediaQuery.sizeOf(context).height * .88,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: EdgeInsets.fromLTRB(compact ? 20 : 28, 22, 18, 0),
              child: Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF2E8),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: BrandColors.orange, size: 23),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome to TalentBridge',
                          style: TextStyle(
                              color: BrandColors.navy,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('A quick guide to your workspace',
                          style: TextStyle(
                              color: BrandColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Skip tutorial',
                  onPressed: _isSaving ? null : _finish,
                  icon: const Icon(Icons.close_rounded),
                ),
              ]),
            ),
            const SizedBox(height: 20),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 20 : 28),
              child: Row(children: [
                for (var i = 0; i < steps.length; i++) ...[
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 5,
                      decoration: BoxDecoration(
                        color: i <= _stepIndex
                            ? BrandColors.orange
                            : const Color(0xFFE9ECF2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  if (i < steps.length - 1) const SizedBox(width: 6),
                ],
              ]),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(compact ? 20 : 28, 24, compact ? 20 : 28, 12),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Column(
                    key: ValueKey(_stepIndex),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F6FA),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(step.icon,
                              size: 29, color: BrandColors.navy),
                        ),
                        const SizedBox(width: 12),
                        Text('STEP ${_stepIndex + 1} OF ${steps.length}',
                            style: const TextStyle(
                                color: BrandColors.orange,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                letterSpacing: .7)),
                      ]),
                      const SizedBox(height: 19),
                      Text(step.title,
                          style: TextStyle(
                            color: BrandColors.navy,
                            fontSize: compact ? 22 : 25,
                            fontWeight: FontWeight.w800,
                            height: 1.18,
                          )),
                      const SizedBox(height: 10),
                      Text(step.description,
                          style: const TextStyle(
                              color: BrandColors.muted,
                              fontSize: 14,
                              height: 1.65)),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF8F1),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(color: const Color(0xFFFFE4CC)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.lightbulb_outline_rounded,
                                size: 19, color: BrandColors.orange),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(step.tip,
                                  style: const TextStyle(
                                      color: BrandColors.navy,
                                      fontSize: 12.5,
                                      height: 1.5)),
                            ),
                          ],
                        ),
                      ),
                      if (step.route != null) ...[
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: () => _visitPage(step),
                          icon: const Icon(Icons.open_in_new_rounded, size: 17),
                          label: Text('Show me ${step.pageLabel}'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: BrandColors.navy,
                            minimumSize: const Size(0, 46),
                            side: const BorderSide(color: BrandColors.border),
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Return to Dashboard to continue the guide.',
                          style: TextStyle(color: BrandColors.muted, fontSize: 11.5),
                        ),
                      ],
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(_error!,
                            style: const TextStyle(
                                color: Color(0xFFB42318), fontSize: 12)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(compact ? 14 : 22, 8, compact ? 14 : 22, 18),
              child: compact
                  ? Column(children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _isSaving ? null : _finish,
                          child: const Text('Skip tutorial'),
                        ),
                      ),
                      Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                        if (backButton != null) ...[
                          backButton,
                          const SizedBox(width: 8),
                        ],
                        nextButton,
                      ]),
                    ])
                  : Row(children: [
                      TextButton(
                        onPressed: _isSaving ? null : _finish,
                        child: const Text('Skip tutorial'),
                      ),
                      const Spacer(),
                      if (backButton != null) ...[
                        backButton,
                        const SizedBox(width: 8),
                      ],
                      nextButton,
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TutorialStep {
  const _TutorialStep({
    required this.icon,
    required this.title,
    required this.description,
    required this.tip,
    this.route,
    this.pageLabel,
  });

  final IconData icon;
  final String title;
  final String description;
  final String tip;
  final String? route;
  final String? pageLabel;
}
