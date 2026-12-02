import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/brand_color.dart';
import '../../../assessment/application/assessment_provider.dart';
import '../../../interviews/presentation/schedule_interview_sheet_screen.dart';
import '../../../messages/application/messages_provider.dart'
    show messagesRepositoryProvider, selectedMessageThreadProvider, messageThreadsProvider;
import '../../application/candidate_ranking_provider.dart';
import '../../application/job_management_provider.dart';
import '../../data/models/candidate_ranking_model.dart';
import '../widgets/candidate_email_dialog.dart';

/// Compares applicants for one selected job by their best graded assessment.
/// The existing assessment creation, invitation, taking, and grading flows
/// remain the source of these results.
class CandidateComparisonDetailScreen extends ConsumerWidget {
  const CandidateComparisonDetailScreen({super.key, required this.jobId});
  final String jobId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = ref.watch(jobDetailProvider(jobId));
    final assessments = ref.watch(jobAssessmentsProvider(jobId));
    final ranking = ref.watch(candidateRankingProvider(jobId));
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 850;
      return SingleChildScrollView(
        padding: EdgeInsets.all(wide ? 28 : 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => context.go('/candidate-comparison'),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('All jobs'),
                ),
                const SizedBox(height: 4),
                Text(
                  job.valueOrNull?.title ?? 'Candidate Comparison',
                  style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      color: BrandColors.navy),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Compare CV match evidence and graded assessment results for this job.',
                  style: TextStyle(color: BrandColors.muted, height: 1.45),
                ),
                TextButton.icon(
                  onPressed: () {
                    ref.invalidate(jobAssessmentsProvider(jobId));
                    ref.invalidate(candidateRankingProvider(jobId));
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh comparison'),
                ),
                const SizedBox(height: 22),
                if (assessments.isLoading && assessments.valueOrNull == null)
                  const Center(child: CircularProgressIndicator())
                else if (assessments.hasError)
                  _ComparisonMessage(
                    icon: Icons.cloud_off_outlined,
                    title: 'Could not load assessment scores',
                    message: assessments.error.toString(),
                    action: TextButton(
                      onPressed: () =>
                          ref.invalidate(jobAssessmentsProvider(jobId)),
                      child: const Text('Retry'),
                    ),
                  )
                else
                  _AssessmentRanking(
                    jobId: jobId,
                    assessments: assessments.valueOrNull ?? const [],
                    cvEntries: ranking.valueOrNull?.rankingEnabled == true
                        ? ranking.valueOrNull!.entries
                        : const [],
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

class _CvShortlist extends StatelessWidget {
  const _CvShortlist({required this.entries});

  final List<({CandidateRankingEntry candidate, num score})> entries;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 900
          ? 3
          : (constraints.maxWidth >= 580 ? 2 : 1);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('CV evidence for graded candidates',
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (index, entry) in entries.indexed)
            SizedBox(
              width: (constraints.maxWidth - 12 * (columns - 1)) / columns,
              child: _CvComparisonCard(
                entry: entry.candidate,
                assessmentScore: entry.score,
                emphasizeInterview: index == 0,
              ),
            ),
        ]),
      ]);
    });
  }
}

class _CvComparisonCard extends StatelessWidget {
  const _CvComparisonCard({
    required this.entry,
    required this.assessmentScore,
    required this.emphasizeInterview,
  });

  final CandidateRankingEntry entry;
  final num assessmentScore;
  final bool emphasizeInterview;

  @override
  Widget build(BuildContext context) {
    final parsedYears = entry.parsedResume?['yearsOfExperience'];
    final initials = entry.name.trim().split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first.toUpperCase())
        .join();
    final years = entry.experienceYears ??
        (parsedYears is num ? parsedYears.toInt() : null);
    final skills = (entry.parsedResume?['skills'] as List? ?? const [])
        .whereType<String>()
        .take(5);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              foregroundImage: entry.avatarUrl?.isNotEmpty == true
                  ? NetworkImage(entry.avatarUrl!)
                  : null,
              child: initials.isEmpty
                  ? const Icon(Icons.person_outline)
                  : Text(initials),
            ),
            title: Text(entry.name),
            subtitle: years == null ? null : Text('$years years of experience'),
          ),
          if (entry.applicationStatus != null)
            Text('Application status · ${entry.applicationStatus}'),
          const SizedBox(height: 8),
          Text('AI match · ${entry.score}%'),
          Text('Best assessment · ${assessmentScore.round()}%'),
          if (entry.insight.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(entry.insight),
          ],
          if (entry.strengths.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('Match highlights', style: Theme.of(context).textTheme.labelLarge),
            for (final highlight in entry.strengths) Text('• $highlight'),
          ],
          if (skills.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, children: [
              for (final skill in skills) Chip(label: Text(skill)),
            ]),
          ],
          _ComparisonActions(
            applicationId: entry.applicationId,
            name: entry.name,
            emphasizeInterview: emphasizeInterview,
          ),
        ]),
      ),
    );
  }
}

class _ComparisonActions extends ConsumerWidget {
  const _ComparisonActions({required this.applicationId, required this.name,
    this.emphasizeInterview = false});

  final String applicationId;
  final String name;
  final bool emphasizeInterview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (applicationId.isEmpty) return const SizedBox.shrink();
    Future<void> schedule() async {
      final inviteSent = await showScheduleInterview(
        context,
        applicationId: applicationId,
      );
      if (inviteSent != true || !context.mounted) return;
      final shouldMessage = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Interview invite sent'),
          content: Text('Would you like to message $name?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Continue'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Message candidate'),
            ),
          ],
        ),
      );
      if (shouldMessage != true || !context.mounted) return;
      try {
        final conversationId = await ref
            .read(messagesRepositoryProvider)
            .startConversationForApplication(applicationId);
        if (!context.mounted) return;
        ref.invalidate(messageThreadsProvider);
        ref.read(selectedMessageThreadProvider.notifier).state = conversationId;
        context.go('/messages');
      } catch (error) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Couldn't start a conversation: $error")),
        );
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (emphasizeInterview)
          FilledButton(
            onPressed: schedule,
            style: FilledButton.styleFrom(backgroundColor: BrandColors.orange,
              foregroundColor: Colors.white),
            child: const Text('Schedule interview'),
          )
        else
          OutlinedButton(
            onPressed: schedule,
            style: OutlinedButton.styleFrom(foregroundColor: BrandColors.orange,
              side: const BorderSide(color: BrandColors.orange)),
            child: const Text('Schedule interview'),
          ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: () async {
            final sent = await showDialog<bool>(
              context: context,
              builder: (_) => CandidateEmailDialog(
                applicationId: applicationId,
                candidateName: name,
                candidateEmail: '',
                startWithOffer: true,
              ),
            );
            if (sent == true && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Offer email sent.')),
              );
            }
          },
          style: FilledButton.styleFrom(backgroundColor: BrandColors.navy),
          child: const Text('Send offer'),
        ),
      ]),
    );
  }
}

class _AssessmentRanking extends StatelessWidget {
  const _AssessmentRanking({
    required this.jobId,
    required this.assessments,
    required this.cvEntries,
  });
  final String jobId;
  final List<Map<String, dynamic>> assessments;
  final List<CandidateRankingEntry> cvEntries;

  List<Map<String, dynamic>> _bestResultsForJob() {
    final bestByCandidate = <String, Map<String, dynamic>>{};
    for (final test in assessments) {
      final job = test['job'];
      if (job is! Map || (job['id'] ?? job['_id']).toString() != jobId) {
        continue;
      }
      final testTitle = (test['title'] ?? 'Assessment').toString();
      for (final raw in test['candidates'] as List? ?? const []) {
        if (raw is! Map) continue;
        final result = Map<String, dynamic>.from(raw);
        final score = result['overallScore'];
        if (result['status']?.toString().toLowerCase() != 'graded' ||
            score is! num) {
          continue;
        }
        final person = result['candidate'];
        if (person is! Map) continue;
        final candidate = Map<String, dynamic>.from(person);
        final id = (candidate['_id'] ?? candidate['id'] ?? '').toString();
        if (id.isEmpty) continue;
        final previous = bestByCandidate[id];
        if (previous == null || score > (previous['overallScore'] as num)) {
          result['candidate'] = candidate;
          result['assessmentTitle'] = testTitle;
          bestByCandidate[id] = result;
        }
      }
    }
    final rows = bestByCandidate.values.toList()
      ..sort((a, b) =>
          (b['overallScore'] as num).compareTo(a['overallScore'] as num));
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final results = _bestResultsForJob();
    if (results.isEmpty) {
      return _ComparisonMessage(
        icon: Icons.fact_check_outlined,
        title: 'No graded assessment results yet',
        message:
            'The comparison will rank candidates after an assessment for this job has graded their submissions.',
        action: OutlinedButton.icon(
          onPressed: () => context.go('/jobs/$jobId/candidates'),
          icon: const Icon(Icons.people_outline),
          label: const Text('View applicants'),
        ),
      );
    }
    final average = (results.fold<num>(
                0, (sum, row) => sum + (row['overallScore'] as num)) /
            results.length)
        .round();
    final categories = <String>{};
    for (final result in results) {
      for (final item in result['categoryScores'] as List? ?? const []) {
        if (item is Map && item['category'] != null) {
          categories.add(item['category'].toString());
        }
      }
    }
    final sortedCategories = categories.toList()..sort();
    final cvByCandidate = {for (final entry in cvEntries) entry.candidateId: entry};
    final gradedCv = <({CandidateRankingEntry candidate, num score})>[];
    for (final result in results) {
      final person = result['candidate'] as Map;
      final id = (person['_id'] ?? person['id']).toString();
      final cv = cvByCandidate[id];
      if (cv != null) {
        gradedCv.add((candidate: cv, score: result['overallScore'] as num));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (gradedCv.isNotEmpty) ...[
        _CvShortlist(entries: gradedCv),
        const SizedBox(height: 22),
      ],
      Wrap(spacing: 12, runSpacing: 12, children: [
        _Metric(label: 'Ranked candidates', value: '${results.length}'),
        _Metric(label: 'Average best score', value: '$average%'),
      ]),
      const SizedBox(height: 22),
      const Text('Assessment ranking',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: BrandColors.navy)),
      const SizedBox(height: 12),
      for (var index = 0; index < results.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _CandidateScoreCard(
            result: results[index],
            rank: index + 1,
            categories: sortedCategories,
            showActions: !cvByCandidate.containsKey(
              ((results[index]['candidate'] as Map)['_id'] ??
                      (results[index]['candidate'] as Map)['id'])
                  .toString(),
            ),
          ),
        ),
    ]);
  }
}

class _CandidateScoreCard extends StatelessWidget {
  const _CandidateScoreCard(
      {required this.result, required this.rank, required this.categories,
      required this.showActions});
  final Map<String, dynamic> result;
  final int rank;
  final List<String> categories;
  final bool showActions;

  @override
  Widget build(BuildContext context) {
    final person = Map<String, dynamic>.from(result['candidate'] as Map);
    final name =
        '${person['firstName'] ?? ''} ${person['lastName'] ?? ''}'.trim();
    final scores = <String, num>{};
    for (final item in result['categoryScores'] as List? ?? const []) {
      if (item is Map && item['category'] != null && item['score'] is num) {
        scores[item['category'].toString()] = item['score'] as num;
      }
    }
    final total = (result['overallScore'] as num).round();
    final application = result['application'];
    final applicationId = application is Map
        ? (application['_id'] ?? application['id'])?.toString()
        : application is String ? application : null;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: Color(0xFFE6EAF0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: const Color(0xFFFFF0E8),
              child: Text('$rank',
                  style: const TextStyle(
                      color: BrandColors.orange, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name.isEmpty ? 'Candidate' : name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: BrandColors.navy)),
                    Text('Best result: ${result['assessmentTitle']}',
                        style: const TextStyle(
                            fontSize: 12, color: BrandColors.muted)),
                  ]),
            ),
            Text('$total%',
                style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    color: BrandColors.orange)),
          ]),
          if (scores.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final category in categories)
              if (scores[category] != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    SizedBox(
                      width: 150,
                      child: Text(category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: BrandColors.muted)),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: (scores[category]!.toDouble() / 100)
                            .clamp(0, 1)
                            .toDouble(),
                        minHeight: 7,
                        borderRadius: BorderRadius.circular(8),
                        backgroundColor: const Color(0xFFF0F2F5),
                        color: BrandColors.orange,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 38,
                      child: Text('${scores[category]!.round()}%',
                          textAlign: TextAlign.end,
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: BrandColors.navy)),
                    ),
                  ]),
                ),
          ],
          if ((result['reportSummary']?.toString().trim().isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(result['reportSummary'].toString(),
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: BrandColors.muted)),
            ),
          if (showActions && applicationId != null)
            _ComparisonActions(applicationId: applicationId, name: name),
        ]),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F8FA),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE6EAF0)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: BrandColors.muted)),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: BrandColors.navy)),
        ]),
      );
}

class _ComparisonMessage extends StatelessWidget {
  const _ComparisonMessage(
      {required this.icon,
      required this.title,
      required this.message,
      this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 36, color: BrandColors.orange),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: BrandColors.navy)),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: BrandColors.muted, height: 1.45)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}
