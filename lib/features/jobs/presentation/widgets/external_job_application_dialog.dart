import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:talentbridge/core/theme/brand_color.dart';
import 'package:talentbridge/features/auth/data/models/user_model.dart';
import 'package:talentbridge/features/jobs/application/job_management_provider.dart';
import 'package:talentbridge/features/jobs/data/models/job_management_model.dart';

class ExternalJobApplicationDialog extends ConsumerStatefulWidget {
  const ExternalJobApplicationDialog({
    super.key,
    required this.job,
    this.user,
  });

  final JobDetail job;
  final UserModel? user;

  @override
  ConsumerState<ExternalJobApplicationDialog> createState() =>
      _ExternalJobApplicationDialogState();
}

class _ExternalJobApplicationDialogState
    extends ConsumerState<ExternalJobApplicationDialog> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  late final TextEditingController _coverNote;
  late final List<TextEditingController> _answers;
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;
  bool _submitted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
    _coverNote = TextEditingController();
    _answers = widget.job.applicationQuestions
        .map((_) => TextEditingController())
        .toList();
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _coverNote.dispose();
    for (final answer in _answers) {
      answer.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await ref.read(jobManagementRepositoryProvider).submitExternalJobApplication(
        widget.job.id,
        {
          'applicantName': _name.text.trim(),
          'applicantEmail': _email.text.trim(),
          if (_phone.text.trim().isNotEmpty)
            'applicantPhone': _phone.text.trim(),
          if (_coverNote.text.trim().isNotEmpty)
            'coverNote': _coverNote.text.trim(),
          'answers': [
            for (var i = 0; i < widget.job.applicationQuestions.length; i++)
              {
                'question': widget.job.applicationQuestions[i],
                'answer': _answers[i].text.trim(),
              },
          ],
        },
      );
      if (mounted) setState(() => _submitted = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _error = error.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 520;
    return Dialog(
      insetPadding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 28, vertical: 20),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.sizeOf(context).height * .9,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 20, 14, 14),
            child: Row(children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E8),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(Icons.send_rounded,
                    color: BrandColors.orange),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _submitted ? 'Application received' : 'Apply for this role',
                      style: const TextStyle(
                        color: BrandColors.navy,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.job.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: BrandColors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close',
                onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded),
              ),
            ]),
          ),
          const Divider(height: 1),
          Flexible(
            child: _submitted
                ? _successContent()
                : Form(
                    key: _formKey,
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                          compact ? 20 : 26, 20, compact ? 20 : 26, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Your details will be shared with the listing admin. They’ll review your application and decide whether to forward it to the employer.',
                            style: TextStyle(
                                color: BrandColors.muted,
                                fontSize: 13,
                                height: 1.55),
                          ),
                          const SizedBox(height: 18),
                          _field(
                            _name,
                            'Full name',
                            validator: (value) => value == null ||
                                    value.trim().length < 2
                                ? 'Enter your name'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            _email,
                            'Email address',
                            keyboardType: TextInputType.emailAddress,
                            readOnly: widget.user != null,
                            validator: (value) => value == null ||
                                    !RegExp(r'^\S+@\S+\.\S+$')
                                        .hasMatch(value.trim())
                                ? 'Enter a valid email address'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          _field(
                            _phone,
                            'Phone number (optional)',
                            keyboardType: TextInputType.phone,
                          ),
                          if (widget.job.applicationQuestions.isNotEmpty) ...[
                            const SizedBox(height: 22),
                            const Text('A few questions',
                                style: TextStyle(
                                    color: BrandColors.navy,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15)),
                            const SizedBox(height: 12),
                            for (var i = 0;
                                i < widget.job.applicationQuestions.length;
                                i++) ...[
                              _field(
                                _answers[i],
                                widget.job.applicationQuestions[i],
                                minLines: 3,
                                maxLines: 5,
                                validator: (value) => value == null ||
                                        value.trim().isEmpty
                                    ? 'Please answer this question'
                                    : null,
                              ),
                              if (i < _answers.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                          const SizedBox(height: 12),
                          _field(
                            _coverNote,
                            'Additional note (optional)',
                            minLines: 3,
                            maxLines: 5,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1F0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(_error!,
                                  style: const TextStyle(
                                      color: Color(0xFFB42318), fontSize: 12)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (!_submitted)
                  TextButton(
                    onPressed: _isSubmitting ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: _submitted
                      ? () => Navigator.pop(context, true)
                      : (_isSubmitting ? null : _submit),
                  style: FilledButton.styleFrom(
                    backgroundColor: BrandColors.orange,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 46),
                  ),
                  icon: _isSubmitting
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Icon(_submitted ? Icons.check_rounded : Icons.send_rounded),
                  label: Text(_isSubmitting
                      ? 'Sending…'
                      : _submitted
                          ? 'Done'
                          : 'Submit application'),
                ),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _successContent() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
                color: const Color(0xFFE8F6EF),
                borderRadius: BorderRadius.circular(22)),
            child: const Icon(Icons.check_rounded,
                size: 34, color: Color(0xFF16845B)),
          ),
          const SizedBox(height: 16),
          const Text('Thanks for applying',
              style: TextStyle(
                  color: BrandColors.navy,
                  fontSize: 21,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text(
            'The admin has received your application and will review it before forwarding it to the employer.',
            textAlign: TextAlign.center,
            style: TextStyle(color: BrandColors.muted, height: 1.55),
          ),
        ]),
      );

  Widget _field(
    TextEditingController controller,
    String label, {
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int minLines = 1,
    int maxLines = 1,
    bool readOnly = false,
  }) =>
      TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        minLines: minLines,
        maxLines: maxLines,
        readOnly: readOnly,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: readOnly ? const Color(0xFFF5F6FA) : Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
        ),
      );
}
