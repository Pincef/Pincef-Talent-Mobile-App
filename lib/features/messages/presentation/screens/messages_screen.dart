import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/paged_list_view.dart';
import '../../../jobs/application/application_provider.dart';
import '../../../jobs/application/job_management_provider.dart';
import '../../../jobs/data/models/application_model.dart';
import '../../../jobs/data/models/job_management_model.dart';
import '../../application/messages_provider.dart';
import '../../application/presence_provider.dart';
import '../../data/messages_repository.dart';

Future<void> _startNewConversation(BuildContext context, WidgetRef ref) async {
  try {
    final jobs = await ref.read(comparisonJobsProvider.future);
    if (!context.mounted) return;
    if (jobs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no jobs to choose from yet.')),
      );
      return;
    }

    final job = await showDialog<JobPosting>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Choose a job'),
        children: [
          SizedBox(
            width: 420,
            height: 360,
            child: ListView.builder(
              itemCount: jobs.length,
              itemBuilder: (_, index) {
                final item = jobs[index];
                return ListTile(
                  title: Text(item.title),
                  subtitle: Text(item.location),
                  onTap: () => Navigator.pop(dialogContext, item),
                );
              },
            ),
          ),
        ],
      ),
    );
    if (job == null || !context.mounted) return;

    final applicants = await ref
        .read(applicationsRepositoryProvider)
        .getAllJobApplications(job.id);
    if (!context.mounted) return;
    final eligibleApplicants = applicants
        .where((applicant) => applicant.candidate.id.isNotEmpty)
        .toList();
    if (eligibleApplicants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This job has no messageable applicants.')),
      );
      return;
    }

    final applicant = await showDialog<JobApplicantSummary>(
      context: context,
      builder: (_) => _ApplicantPickerDialog(applicants: eligibleApplicants),
    );
    if (applicant == null || !context.mounted) return;

    final conversationId = await ref
        .read(messagesRepositoryProvider)
        .startConversationForApplication(applicant.id);
    if (!context.mounted) return;
    ref.invalidate(messageThreadsProvider);
    ref.read(selectedMessageThreadProvider.notifier).state = conversationId;
  } catch (error) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Couldn't start a conversation: $error")),
    );
  }
}

class _ApplicantPickerDialog extends StatefulWidget {
  const _ApplicantPickerDialog({required this.applicants});

  final List<JobApplicantSummary> applicants;

  @override
  State<_ApplicantPickerDialog> createState() => _ApplicantPickerDialogState();
}

class _ApplicantPickerDialogState extends State<_ApplicantPickerDialog> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final applicants = widget.applicants.where((applicant) {
      final candidate = applicant.candidate;
      final name = '${candidate.firstName} ${candidate.lastName}'.toLowerCase();
      return query.isEmpty ||
          name.contains(query) ||
          candidate.email.toLowerCase().contains(query);
    }).toList();

    return AlertDialog(
      title: const Text('Choose an applicant'),
      content: SizedBox(
        width: 420,
        height: 400,
        child: Column(
          children: [
            TextField(
              autofocus: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search applicants',
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: applicants.isEmpty
                  ? const Center(child: Text('No matching applicants.'))
                  : ListView.builder(
                      itemCount: applicants.length,
                      itemBuilder: (_, index) {
                        final applicant = applicants[index];
                        return ListTile(
                          leading: const CircleAvatar(
                              child: Icon(Icons.person_outline)),
                          title: Text(
                              '${applicant.candidate.firstName} ${applicant.candidate.lastName}'),
                          subtitle: Text(applicant.status.label),
                          onTap: () => Navigator.pop(context, applicant),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(messageThreadsProvider);

    return threads.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) =>
          Center(child: Text('Unable to load messages: $error')),
      data: (items) {
        final selectedNotifier =
            ref.read(selectedMessageThreadProvider.notifier);

        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 760;
            // Auto-selecting the top thread is desktop-only behavior — the
            // two-pane layout would otherwise show an empty "select a
            // conversation" pane on first load. On mobile this must NOT
            // run, or every visit (including tapping the back arrow, which
            // sets selection back to null and would immediately trigger
            // this again) jumps straight past the thread list.
            if (!compact &&
                ref.read(selectedMessageThreadProvider) == null &&
                items.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback(
                  (_) => selectedNotifier.state = items.first.id);
            }
            final selectedId = ref.watch(selectedMessageThreadProvider);
            // Null-safe on purpose: selectedId can point at a thread this
            // particular fetch doesn't have yet (a brand-new conversation,
            // or a stale id left over from a previous session/user) — that
            // should read as "nothing selected", not crash the screen.
            MessageThread? selectedThread;
            for (final t in items) {
              if (t.id == selectedId) {
                selectedThread = t;
                break;
              }
            }

            if (!compact) {
              return Column(
                children: [
                  _MessagesHeader(
                    compact: false,
                    onNewConversation: () =>
                        _startNewConversation(context, ref),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        SizedBox(
                            width: 250, child: _ThreadList(threads: items)),
                        const VerticalDivider(width: 1),
                        Expanded(
                          child: selectedThread == null
                              ? const Center(
                                  child: Text('Select a conversation'))
                              : _ConversationPane(
                                  key: ValueKey(selectedThread.id),
                                  thread: selectedThread,
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            // Mobile: list and conversation are two separate "screens" —
            // tapping a thread pushes into it, the header's back arrow pops
            // back to the list. Nothing shows both at once on a phone width.
            if (selectedThread == null) {
              return Column(
                children: [
                  _MessagesHeader(
                    compact: true,
                    onNewConversation: () =>
                        _startNewConversation(context, ref),
                  ),
                  Expanded(child: _ThreadList(threads: items)),
                ],
              );
            }
            return _ConversationPane(
              key: ValueKey(selectedThread.id),
              thread: selectedThread,
              onBack: () => selectedNotifier.state = null,
            );
          },
        );
      },
    );
  }
}

class _MessagesHeader extends ConsumerWidget {
  const _MessagesHeader({
    required this.compact,
    required this.onNewConversation,
  });

  final bool compact;
  final VoidCallback onNewConversation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: Colors.white,
      padding:
          EdgeInsets.fromLTRB(compact ? 16 : 26, 16, compact ? 16 : 26, 14),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Messages & Talent Outreach',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary),
                ),
                SizedBox(height: 3),
                Text(
                  'Message candidates and use saved reply templates.',
                  style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          if (!compact) ...[
            OutlinedButton.icon(
              onPressed: () async {
                final selected = await showDialog<MessageInboxFilter>(
                  context: context,
                  builder: (dialogContext) => SimpleDialog(
                    title: const Text('Filter conversations'),
                    children: [
                      for (final filter in MessageInboxFilter.values)
                        RadioListTile<MessageInboxFilter>(
                          value: filter,
                          groupValue: ref.read(messageInboxFilterProvider),
                          title: Text(filter == MessageInboxFilter.all
                              ? 'All conversations'
                              : 'Unread only'),
                          onChanged: (value) =>
                              Navigator.pop(dialogContext, value),
                        ),
                    ],
                  ),
                );
                if (selected != null) {
                  ref.read(messageInboxFilterProvider.notifier).state =
                      selected;
                }
              },
              icon: const Icon(Icons.tune, size: 12),
              label: const Text('Filter Inbox', style: TextStyle(fontSize: 9)),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.divider),
              ),
            ),
            const SizedBox(width: 8),
          ],
          FilledButton.icon(
            onPressed: onNewConversation,
            icon: const Icon(Icons.add, size: 13),
            label:
                const Text('New Conversation', style: TextStyle(fontSize: 9)),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.orange,
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThreadList extends ConsumerStatefulWidget {
  const _ThreadList({required this.threads});

  final List<MessageThread> threads;

  @override
  ConsumerState<_ThreadList> createState() => _ThreadListState();
}

class _ThreadListState extends ConsumerState<_ThreadList> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final threads = widget.threads;
    final selected = ref.watch(selectedMessageThreadProvider);
    final filter = ref.watch(messageInboxFilterProvider);
    final query = _query.trim().toLowerCase();
    final visibleThreads = threads.where((thread) {
      final matchesQuery = query.isEmpty ||
          thread.name.toLowerCase().contains(query) ||
          thread.role.toLowerCase().contains(query) ||
          thread.preview.toLowerCase().contains(query);
      final matchesFilter =
          filter == MessageInboxFilter.all || thread.unread;
      return matchesQuery && matchesFilter;
    }).toList();

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search candidates',
                hintStyle: const TextStyle(fontSize: 9),
                prefixIcon: const Icon(Icons.search, size: 14),
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(3),
                  borderSide: const BorderSide(color: AppColors.divider),
                ),
              ),
            ),
          ),
          _InboxTabs(
            unreadCount: threads.where((t) => t.unread).length,
            selected: filter,
            onSelected: (value) =>
                ref.read(messageInboxFilterProvider.notifier).state = value,
          ),
          Expanded(
            child: visibleThreads.isEmpty
                ? Center(
                    child: Text(
                      query.isNotEmpty
                          ? 'No conversations match your search.'
                          : filter == MessageInboxFilter.unread
                              ? 'You have no unread conversations.'
                              : 'No conversations yet.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textSecondary),
                    ),
                  )
                : PagedListView<MessageThread>(
                    items: visibleThreads,
                    pageSize: 12,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, color: AppColors.divider),
                    itemBuilder: (_, thread, i) {
                final active = selected == thread.id;
                final online = ref.watch(presenceProvider
                    .select((p) => p[thread.partnerId]?.online ?? false));
                return InkWell(
                  onTap: () => ref
                      .read(selectedMessageThreadProvider.notifier)
                      .state = thread.id,
                  child: Container(
                    color: active ? const Color(0xFFFFF1E7) : null,
                    padding: const EdgeInsets.all(11),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _PresenceAvatar(
                            name: thread.name, size: 30, online: online),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      thread.name,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: thread.unread
                                            ? FontWeight.w800
                                            : FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  Text(thread.time,
                                      style: TextStyle(
                                        fontSize: 7.5,
                                        color: thread.unread
                                            ? AppColors.orange
                                            : AppColors.textSecondary,
                                        fontWeight: thread.unread
                                            ? FontWeight.w700
                                            : FontWeight.w400,
                                      )),
                                ],
                              ),
                              Text(thread.role,
                                  style: const TextStyle(
                                      fontSize: 8,
                                      color: AppColors.textSecondary)),
                              const SizedBox(height: 4),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      thread.preview,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 8.5,
                                        color: thread.unread
                                            ? AppColors.textPrimary
                                            : AppColors.textSecondary,
                                        fontWeight: thread.unread
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  if (thread.unread) ...[
                                    const SizedBox(width: 6),
                                    _UnreadBadge(count: thread.unreadCount),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _InboxTabs extends StatelessWidget {
  const _InboxTabs({
    required this.unreadCount,
    required this.selected,
    required this.onSelected,
  });
  final int unreadCount;
  final MessageInboxFilter selected;
  final ValueChanged<MessageInboxFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 7),
      child: Row(
        children: [
          _Tab(
            text: 'All',
            active: selected == MessageInboxFilter.all,
            onTap: () => onSelected(MessageInboxFilter.all),
          ),
          const SizedBox(width: 12),
          _Tab(
            text: unreadCount == 0 ? 'Unread' : 'Unread ($unreadCount)',
            active: selected == MessageInboxFilter.unread,
            onTap: () => onSelected(MessageInboxFilter.unread),
          ),
          const Spacer(),
          if (unreadCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                  color: AppColors.navy,
                  borderRadius: BorderRadius.circular(3)),
              child: Text('$unreadCount',
                  style: const TextStyle(fontSize: 7, color: Colors.white)),
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.text, required this.onTap, this.active = false});

  final String text;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 9,
            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
            color: active ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ConversationPane extends ConsumerStatefulWidget {
  const _ConversationPane({super.key, required this.thread, this.onBack});

  final MessageThread thread;
  // Non-null only in the mobile flow, where the header needs a back arrow
  // to return to the thread list.
  final VoidCallback? onBack;

  @override
  ConsumerState<_ConversationPane> createState() => _ConversationPaneState();
}

class _ConversationPaneState extends ConsumerState<_ConversationPane> {
  final _controller = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text;
    if (text.trim().isEmpty || _isSending) return;
    setState(() => _isSending = true);
    try {
      await ref
          .read(conversationProvider(widget.thread.id).notifier)
          .send(text);
      if (mounted && _controller.text == text) _controller.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Message could not be sent: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final conversation = ref.watch(conversationProvider(widget.thread.id));

    return Container(
      color: const Color(0xFFF9FAFB),
      child: conversation.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (messages) => Column(
          children: [
            _ConversationHeader(thread: widget.thread, onBack: widget.onBack),
            Expanded(
              child: Column(children: [
                const Padding(
                  padding: EdgeInsets.only(top: 16, bottom: 10),
                  child: Text('Today',
                      style: TextStyle(
                          fontSize: 8, color: AppColors.textSecondary)),
                ),
                Expanded(
                  child: PagedListView<ChatMessage>(
                    items: messages,
                    pageSize: 30,
                    startAtEnd: true,
                    previousLabel: 'Older messages',
                    nextLabel: 'Newer messages',
                    padding: const EdgeInsets.fromLTRB(24, 6, 24, 8),
                    itemBuilder: (_, message, __) => _Bubble(message: message),
                  ),
                ),
              ]),
            ),
            _SuggestedReplies(
              candidateName: widget.thread.name,
              controller: _controller,
            ),
            _Composer(
              controller: _controller,
              candidateName: widget.thread.name,
              isSending: _isSending,
              onSend: _send,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationHeader extends ConsumerWidget {
  const _ConversationHeader({required this.thread, this.onBack});

  final MessageThread thread;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presence =
        ref.watch(presenceProvider.select((p) => p[thread.partnerId]));
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
      child: Row(
        children: [
          if (onBack != null) ...[
            IconButton(
                icon: const Icon(Icons.arrow_back, size: 18),
                onPressed: onBack,
                padding: EdgeInsets.zero),
            const SizedBox(width: 4),
          ],
          _PresenceAvatar(
              name: thread.name, size: 36, online: presence?.online ?? false),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(thread.name,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800)),
                Text(
                  [thread.role, presence?.statusLabel]
                      .where((s) => s != null && s.isNotEmpty)
                      .join(' · '),
                  style: TextStyle(
                    fontSize: 8,
                    color: presence?.online == true
                        ? const Color(0xFF16A34A)
                        : AppColors.textSecondary,
                    fontWeight: presence?.online == true
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (message.status) {
      MessageStatus.sent => 'Sent',
      MessageStatus.delivered => 'Delivered',
      MessageStatus.read => 'Read',
      null => null,
    };
    return Align(
      alignment: message.isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 330),
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: message.isMine ? AppColors.navy : Colors.white,
          borderRadius: BorderRadius.circular(5),
          boxShadow: message.isMine
              ? null
              : const [BoxShadow(color: Color(0x11000000), blurRadius: 4)],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                  fontSize: 9,
                  height: 1.4,
                  color: message.isMine ? Colors.white : AppColors.textPrimary),
            ),
            const SizedBox(height: 7),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                statusLabel == null
                    ? _shortTime(message.time)
                    : '${_shortTime(message.time)}   $statusLabel',
                style: TextStyle(
                    fontSize: 7,
                    color: message.isMine
                        ? Colors.white70
                        : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortTime(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
  }
}

class _SuggestedReplies extends StatelessWidget {
  const _SuggestedReplies({
    required this.candidateName,
    required this.controller,
  });

  final String candidateName;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final firstName = candidateName.trim().split(' ').first;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 7),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            const Text('✨ Suggested Next Steps',
                style: TextStyle(fontSize: 8, color: AppColors.orange)),
            const SizedBox(width: 9),
            _Suggestion(
              label: 'Confirm interview time',
              message:
                  'Hi $firstName, please confirm whether the interview time in your email works for you.',
              controller: controller,
            ),
            _Suggestion(
              label: 'Share interview preparation',
              message:
                  'Hi $firstName, please let me know if you would like any additional information to prepare for the interview.',
              controller: controller,
            ),
            _Suggestion(
              label: 'Ask a question',
              message:
                  'Hi $firstName, do you have any questions about the role or the interview process?',
              controller: controller,
            ),
          ],
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({
    required this.label,
    required this.message,
    required this.controller,
  });

  final String label;
  final String message;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 7.5)),
        visualDensity: VisualDensity.compact,
        onPressed: () {
          controller.value = TextEditingValue(
            text: message,
            selection: TextSelection.collapsed(offset: message.length),
          );
        },
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.candidateName,
    required this.isSending,
    required this.onSend,
  });

  final TextEditingController controller;
  final String candidateName;
  final bool isSending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
            color: const Color(0xFFF6F7F9),
            borderRadius: BorderRadius.circular(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: controller,
              onSubmitted: (_) => onSend(),
              maxLines: null,
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Type a message to this candidate...',
                hintStyle:
                    TextStyle(fontSize: 9, color: AppColors.textSecondary),
              ),
              style: const TextStyle(fontSize: 9),
            ),
            const SizedBox(height: 11),
            Row(
              children: [
                PopupMenuButton<int>(
                  tooltip: 'Insert a message template',
                  onSelected: (index) {
                    final firstName = candidateName.split(' ').first;
                    final templates = [
                      'Hi $firstName, thank you for your interest in the role. Do you have any questions about the next steps?',
                      'Hi $firstName, please confirm whether the interview time in your email works for you.',
                      'Hi $firstName, we have received your message and will get back to you shortly.',
                    ];
                    final text = templates[index];
                    controller.value = TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(offset: text.length),
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 0, child: Text('Application follow-up')),
                    PopupMenuItem(value: 1, child: Text('Interview confirmation')),
                    PopupMenuItem(value: 2, child: Text('Response received')),
                  ],
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Icon(Icons.article_outlined,
                          size: 14, color: AppColors.textSecondary),
                      SizedBox(width: 5),
                      Text('Templates',
                          style: TextStyle(
                              fontSize: 8, color: AppColors.textSecondary)),
                    ]),
                  ),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: isSending ? null : onSend,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    minimumSize: const Size(62, 25),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(3)),
                  ),
                  child: isSending
                      ? const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Send  ▸', style: TextStyle(fontSize: 8)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PresenceAvatar extends StatelessWidget {
  const _PresenceAvatar(
      {required this.name, required this.size, required this.online});

  final String name;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final dotSize = size * .3;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          _Avatar(name: name, size: size),
          if (online)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: const Color(0xFF16A34A),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _UnreadBadge extends StatelessWidget {
  const _UnreadBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 15),
      height: 15,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
          color: AppColors.orange, borderRadius: BorderRadius.circular(8)),
      child: Text(
        count > 9 ? '9+' : '$count',
        style: const TextStyle(
            fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.size});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFFFFDFC8),
      child: Text(
        name.isEmpty ? '?' : name.substring(0, 1),
        style: TextStyle(
            fontSize: size * .38,
            fontWeight: FontWeight.w800,
            color: AppColors.orange),
      ),
    );
  }
}
