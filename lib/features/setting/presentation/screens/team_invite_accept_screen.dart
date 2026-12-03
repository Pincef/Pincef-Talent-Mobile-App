import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:talentbridge/features/auth/application/auth_provider.dart';
import 'package:talentbridge/features/setting/application/team_provider.dart';

class TeamInviteAcceptScreen extends ConsumerStatefulWidget {
  const TeamInviteAcceptScreen({super.key, required this.token});
  final String token;

  @override
  ConsumerState<TeamInviteAcceptScreen> createState() => _TeamInviteAcceptScreenState();
}

class _TeamInviteAcceptScreenState extends ConsumerState<TeamInviteAcceptScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _accept() async {
    setState(() { _busy = true; _error = null; });
    try {
      await ref.read(teamRepositoryProvider).accept(widget.token);
      await ref.read(authProvider.notifier).refreshSession();
      if (mounted) context.go('/dashboard');
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not accept invitation: $e');
    } finally { if (mounted) setState(() => _busy = false); }
  }

  @override
  Widget build(BuildContext context) {
    final validToken = RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(widget.token);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(20),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.groups_2_outlined,
                      size: 44, color: Color(0xFFFF7A1A)),
                  const SizedBox(height: 14),
                  const Text('Join a company team',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    validToken
                        ? 'Accept this invitation to join the company’s shared recruiting workspace. Sign in with the recruiter email address that received the invitation.'
                        : 'This invitation link is invalid. Ask the company admin to send a new one.',
                    textAlign: TextAlign.center,
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center),
                    ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: !validToken || _busy ? null : _accept,
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Accept invitation'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
