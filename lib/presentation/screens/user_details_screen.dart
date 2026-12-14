import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/di/service_locator.dart';
import '../../core/navigation/smooth_page_route.dart';
import '../../core/services/database_service.dart';
import '../../core/theme/app_theme.dart';
import '../../logic/auth_bloc/auth_bloc.dart';
import '../../logic/export_cubit/export_cubit.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/feedback_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_banner.dart';
import '../widgets/step_progress_header.dart';
import 'bug_description_screen.dart';
import 'login_screen.dart';

/// Step 1: Collects reporter name, email, and contact information, and
/// provides owner access to saved entry count and biometric-gated CSV export.
class UserDetailsScreen extends StatelessWidget {
  const UserDetailsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExportCubit>(
      create: (_) => sl<ExportCubit>(),
      child: const _UserDetailsView(),
    );
  }
}

class _UserDetailsView extends StatefulWidget {
  const _UserDetailsView();

  @override
  State<_UserDetailsView> createState() => _UserDetailsViewState();
}

class _UserDetailsViewState extends State<_UserDetailsView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;
  int _savedCount = 0;

  @override
  void initState() {
    super.initState();
    final formState = context.read<FeedbackFormBloc>().state;
    _nameController = TextEditingController(text: formState.userName);
    _emailController = TextEditingController(text: formState.userEmail);
    _contactController = TextEditingController(text: formState.userContact);
    _refreshFeedbackCount();
  }

  Future<void> _refreshFeedbackCount() async {
    try {
      final count = await sl<DatabaseService>().getFeedbackCount();
      if (!mounted) return;
      setState(() => _savedCount = count);
    } catch (_) {
      // Keep zero count if SQLite is unavailable in test environments.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    context.read<FeedbackFormBloc>().add(
          FeedbackUserDetailsUpdated(
            userName: _nameController.text,
            userEmail: _emailController.text,
            userContact: _contactController.text,
          ),
        );

    Navigator.of(context).push(
      SmoothPageRoute<void>(
        builder: (_) => const BugDescriptionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthUnauthenticated) {
          Navigator.of(context).pushAndRemoveUntil(
            SmoothPageRoute<void>(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        }
      },
      child: BlocConsumer<ExportCubit, ExportState>(
        listener: (context, exportState) {
          if (exportState is ExportSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(
                  'Exported ${exportState.result.recordCount} record(s) to '
                  'Downloads/FeedbackCollector/${exportState.result.fileName}',
                ),
              ),
            );
          }
        },
        builder: (context, exportState) {
          final isExporting = exportState is ExportLoading;

          return Scaffold(
            appBar: AppBar(
              title: const Text('New Feedback'),
              actions: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      '$_savedCount saved',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: isExporting
                      ? null
                      : () => context
                          .read<ExportCubit>()
                          .exportWithBiometricGate(),
                  icon: isExporting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.fingerprint_rounded, size: 18),
                  label: const Text('Export'),
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () {
                    context.read<AuthBloc>().add(const AuthSignOutRequested());
                  },
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
            body: SafeArea(
              child: Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (exportState is ExportFailure) ...[
                      StatusBanner(
                        message: exportState.failure.message,
                        isError: true,
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    const StepProgressHeader(
                      currentStep: 1,
                      totalSteps: 3,
                      title: 'User details',
                      subtitle:
                          'Enter the reporter name, email, and contact number.',
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    FeedbackTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      hint: 'Alex Rivera',
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter the user name.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FeedbackTextField(
                      controller: _emailController,
                      label: 'Email Address',
                      hint: 'alex@company.com',
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty || !text.contains('@')) {
                          return 'Please enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FeedbackTextField(
                      controller: _contactController,
                      label: 'Contact Number / Handle',
                      hint: '+1 555 019 2834',
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a contact number or handle.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(
                      label: 'Continue',
                      icon: Icons.arrow_forward_rounded,
                      onPressed: _onContinue,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
