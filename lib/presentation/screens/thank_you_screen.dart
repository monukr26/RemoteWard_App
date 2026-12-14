import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/service_locator.dart';
import '../../core/navigation/smooth_page_route.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/feedback_entry.dart';
import '../../logic/export_cubit/export_cubit.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_banner.dart';
import 'user_details_screen.dart';

/// Confirmation screen displaying stored integrity details, biometric-gated CSV
/// export, and an automatic 4-second redirect back to [UserDetailsScreen].
class ThankYouScreen extends StatelessWidget {
  const ThankYouScreen({
    super.key,
    required this.entry,
  });

  final FeedbackEntry entry;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExportCubit>(
      create: (_) => sl<ExportCubit>(),
      child: _ThankYouView(entry: entry),
    );
  }
}

class _ThankYouView extends StatefulWidget {
  const _ThankYouView({required this.entry});

  final FeedbackEntry entry;

  @override
  State<_ThankYouView> createState() => _ThankYouViewState();
}

class _ThankYouViewState extends State<_ThankYouView> {
  static const int _initialCountdownSeconds = 4;

  Timer? _countdownTimer;
  int _secondsRemaining = _initialCountdownSeconds;
  bool _isPaused = false;
  bool _hasRedirected = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isPaused) return;
      if (_secondsRemaining <= 1) {
        timer.cancel();
        _redirectToUserDetails();
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  void _pauseCountdown() {
    if (_isPaused) return;
    _countdownTimer?.cancel();
    setState(() => _isPaused = true);
  }

  void _redirectToUserDetails() {
    if (_hasRedirected || !mounted) return;
    _hasRedirected = true;
    _countdownTimer?.cancel();
    context.read<FeedbackFormBloc>().add(const ResetFeedbackForm());
    Navigator.of(context).pushAndRemoveUntil(
      SmoothPageRoute<void>(
        builder: (_) => const UserDetailsScreen(),
      ),
      (_) => false,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entry = widget.entry;

    return BlocListener<ExportCubit, ExportState>(
      listener: (context, exportState) {
        if (exportState is ExportLoading) {
          _pauseCountdown();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Spacer(),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: 0.65 + (0.35 * value),
                        child: child,
                      ),
                    );
                  },
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF5),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: Color(0xFF059669),
                      size: 32,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Feedback recorded.',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your report has been securely stored in SQLite with a '
                  'SHA-256 tamper-detection hash.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: const Color(0xFF64748B),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      children: [
                        _SummaryRow(label: 'Issue', value: entry.bugTitle),
                        const Divider(height: AppSpacing.lg),
                        _SummaryRow(
                          label: 'Reporter',
                          value: '${entry.userName} (${entry.userContact})',
                        ),
                        const Divider(height: AppSpacing.lg),
                        _SummaryRow(
                          label: 'Device',
                          value: entry.userDevice,
                        ),
                        const Divider(height: AppSpacing.lg),
                        _SummaryRow(
                          label: 'Sync Status',
                          value: entry.syncStatus,
                        ),
                        const Divider(height: AppSpacing.lg),
                        _SummaryRow(
                          label: 'SHA-256',
                          value: '${entry.integrityHash.substring(0, 12)}...',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                BlocBuilder<ExportCubit, ExportState>(
                  builder: (context, exportState) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (exportState is ExportSuccess) ...[
                          StatusBanner(
                            message:
                                'Exported ${exportState.result.recordCount} '
                                'record(s) to Downloads/FeedbackCollector/${exportState.result.fileName}',
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ] else if (exportState is ExportFailure) ...[
                          StatusBanner(
                            message: exportState.failure.message,
                            isError: true,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        OutlinedButton.icon(
                          onPressed: exportState is ExportLoading
                              ? null
                              : () => context
                                  .read<ExportCubit>()
                                  .exportWithBiometricGate(),
                          icon: const Icon(Icons.fingerprint_rounded),
                          label: Text(
                            exportState is ExportLoading
                                ? exportState.message
                                : 'Export CSV to Downloads',
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const Spacer(),
                Center(
                  child: Text(
                    _isPaused
                        ? 'Auto-redirect paused during export'
                        : 'Redirecting to User Details in ${_secondsRemaining}s...',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: 'Submit Another Feedback',
                  onPressed: _redirectToUserDetails,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 92,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: const Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
