import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talentbridge/core/theme/brand_color.dart';
import 'package:talentbridge/features/auth/application/auth_provider.dart';
import 'package:talentbridge/core/entitlements/module_codes.dart';
import 'package:talentbridge/features/setting/application/team_provider.dart';

class TeamManagementScreen extends ConsumerStatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  ConsumerState<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends ConsumerState<TeamManagementScreen> {
  bool _auditVisible = false;
  bool _busy = false;

  Future<void> _invite() async {
    final email = TextEditingController();
    var role = 'recruiter';
    final form = GlobalKey<FormState>();
    final submit = await showDialog<(String, String)?>(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setModal) => AlertDialog(
      title: const Text('Invite teammate'),
      content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextFormField(controller: email, autofocus: true, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Work email'), validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(value: role, decoration: const InputDecoration(labelText: 'Access role'), items: const [DropdownMenuItem(value: 'recruiter', child: Text('Recruiter · manage hiring')), DropdownMenuItem(value: 'reviewer', child: Text('Reviewer · view only')), DropdownMenuItem(value: 'admin', child: Text('Admin · manage team'))], onChanged: (v) { if (v != null) setModal(() => role = v); }),
        const SizedBox(height: 8),
        const Text('They need a verified recruiter account using this email to accept the invitation.', style: TextStyle(fontSize: 12, color: BrandColors.muted)),
      ])),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () { if (form.currentState!.validate()) Navigator.pop(ctx, (email.text.trim(), role)); }, child: const Text('Send invite'))],
    )));
    email.dispose();
    if (submit == null) return;
    setState(() => _busy = true);
    try {
      await ref.read(teamRepositoryProvider).invite(submit.$1, submit.$2);
      ref.invalidate(teamDataProvider);
      if (mounted) _toast('Invitation sent to ${submit.$1}.');
    } catch (e) { if (mounted) _toast('Could not send invitation: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _do(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try { await action(); ref.invalidate(teamDataProvider); ref.invalidate(companyAuditProvider); if (mounted) _toast(success); }
    catch (e) { if (mounted) _toast('Action failed: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  void _toast(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    if (user == null || !user.hasModule(ModuleCodes.teamManagement)) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.groups_2_outlined, size: 42, color: BrandColors.orange), const SizedBox(height: 12),
        const Text('Team Management', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)), const SizedBox(height: 8),
        const Text('Invite and manage teammates on Professional and Business plans. Each plan includes a set number of additional seats.', textAlign: TextAlign.center), const SizedBox(height: 16),
        FilledButton(onPressed: () => context.go('/payments'), child: const Text('View plans')),
      ])))));
    }
    final team = ref.watch(teamDataProvider);
    return team.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 500), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.groups_outlined, size: 40), const SizedBox(height: 12), Text('Team settings could not be loaded. $e', textAlign: TextAlign.center), TextButton(onPressed: () => ref.invalidate(teamDataProvider), child: const Text('Try again'))]))),
      data: (data) {
        final manager = data['currentRole'] == 'owner' || data['currentRole'] == 'admin';
        final members = (data['members'] as List? ?? const []).cast<Map>();
        final invites = (data['invitations'] as List? ?? const []).cast<Map>();
        final used = (data['usedSeats'] as num?)?.toInt() ?? 0;
        final pending = (data['pendingSeats'] as num?)?.toInt() ?? 0;
        final limit = (data['seatLimit'] as num?)?.toInt() ?? 0;
        return ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(data['company']?['name']?.toString() ?? 'Company team', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)), const SizedBox(height: 4), const Text('Manage access to your shared hiring workflow.', style: TextStyle(color: BrandColors.muted))])), if (manager) FilledButton.icon(onPressed: _busy || used + pending >= limit ? null : _invite, icon: const Icon(Icons.person_add_alt_1), label: const Text('Invite teammate'))]),
          const SizedBox(height: 16),
          Card(child: ListTile(leading: const Icon(Icons.event_seat_outlined), title: Text('$used of $limit teammate seats used'), subtitle: Text('$pending pending ${pending == 1 ? 'invitation' : 'invitations'} reserve a seat'), trailing: SizedBox(width: 150, child: LinearProgressIndicator(value: limit == 0 ? 0 : (used + pending) / limit)))),
          const SizedBox(height: 18), const Text('TEAM MEMBERS', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: .6)), const SizedBox(height: 8),
          Card(child: Column(children: [for (final member in members) _memberRow(member, manager)])),
          if (invites.isNotEmpty) ...[const SizedBox(height: 18), const Text('PENDING INVITATIONS', style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: .6)), const SizedBox(height: 8), Card(child: Column(children: [for (final invite in invites) ListTile(leading: const CircleAvatar(child: Icon(Icons.mail_outline)), title: Text(invite['email']?.toString() ?? ''), subtitle: Text('${_roleLabel(invite['role']?.toString())} · expires ${_date(invite['expiresAt'])}'), trailing: manager ? IconButton(tooltip: 'Revoke invitation', onPressed: _busy ? null : () => _confirm('Revoke invitation?', 'They will no longer be able to join this company.', () => _do(() => ref.read(teamRepositoryProvider).revoke(invite['id'].toString()), 'Invitation revoked.')), icon: const Icon(Icons.close)) : null)]))],
          const SizedBox(height: 20),
          if (manager) ...[
            OutlinedButton.icon(onPressed: () => setState(() => _auditVisible = !_auditVisible), icon: const Icon(Icons.history), label: Text(_auditVisible ? 'Hide audit trail' : 'View audit trail')),
            if (_auditVisible) _auditList(),
          ],
          if (_busy) const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator()),
        ]);
      },
    );
  }

  Widget _memberRow(Map member, bool manager) {
    final id = member['id'].toString();
    final role = member['role']?.toString() ?? 'recruiter';
    final owner = role == 'owner';
    return ListTile(
      leading: CircleAvatar(child: Text((member['name']?.toString().isNotEmpty == true ? member['name'].toString()[0] : '?').toUpperCase())),
      title: Text(member['name']?.toString() ?? ''), subtitle: Text(member['email']?.toString() ?? ''),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (manager && !owner) DropdownButton<String>(value: role, underline: const SizedBox.shrink(), items: const [DropdownMenuItem(value: 'admin', child: Text('Admin')), DropdownMenuItem(value: 'recruiter', child: Text('Recruiter')), DropdownMenuItem(value: 'reviewer', child: Text('Reviewer'))], onChanged: _busy ? null : (next) { if (next != null && next != role) _do(() => ref.read(teamRepositoryProvider).setRole(id, next), 'Team role updated.'); }),
        if (!manager || owner) Chip(label: Text(_roleLabel(role))),
        if (manager && !owner) IconButton(tooltip: 'Remove teammate', onPressed: _busy ? null : () => _confirm('Remove teammate?', 'This will revoke their access to this company immediately.', () => _do(() => ref.read(teamRepositoryProvider).remove(id), 'Teammate removed.')), icon: const Icon(Icons.person_remove_outlined)),
      ]),
    );
  }

  Widget _auditList() => ref.watch(companyAuditProvider).when(
    loading: () => const Padding(padding: EdgeInsets.all(18), child: Center(child: CircularProgressIndicator())),
    error: (e, _) => Padding(padding: const EdgeInsets.all(16), child: Text('Could not load audit trail: $e')),
    data: (items) => Card(child: items.isEmpty ? const Padding(padding: EdgeInsets.all(16), child: Text('No recorded team or hiring actions yet.')) : Column(children: [for (final item in items) ListTile(dense: true, leading: const Icon(Icons.history, size: 18), title: Text(_actionLabel(item['action']?.toString())), subtitle: Text('${_actorName(item['actorId'])} · ${_date(item['createdAt'])}'))])),
  );

  Future<void> _confirm(String title, String message, Future<void> Function() action) async {
    final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(message), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm'))]));
    if (yes == true) await action();
  }

  String _roleLabel(String? role) => switch (role) {'owner' => 'Owner', 'admin' => 'Admin', 'reviewer' => 'Reviewer', _ => 'Recruiter'};
  String _actorName(dynamic actor) => actor is Map ? '${actor['firstName'] ?? ''} ${actor['lastName'] ?? ''}'.trim().ifEmpty(actor['email']?.toString() ?? 'Team member') : 'Team member';
  String _actionLabel(String? action) => (action ?? 'Activity').replaceAll('.', ' ').replaceAll('_', ' ');
  String _date(dynamic value) { final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal(); return date == null ? '—' : '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}'; }
}

extension on String { String ifEmpty(String fallback) => isEmpty ? fallback : this; }
