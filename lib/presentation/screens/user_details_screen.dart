import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/feedback_entry.dart';
import '../../logic/auth_bloc/auth_bloc.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/feedback_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/step_progress_header.dart';
import 'bug_description_screen.dart';
import 'login_screen.dart';

/// Step 1: Collects reporter identity, feedback category, and severity.
class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key});

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late FeedbackCategory _selectedCategory;
  late FeedbackSeverity _selectedSeverity;

  @override
  void initState() {
    super.initState();
    final formState = context.read<FeedbackFormBloc>().state;
    final authState = context.read<AuthBloc>().state;
    final authUser =
        authState is AuthAuthenticated ? authState.user : null;

    _nameController = TextEditingController(
      text: formState.reporterName.isNotEmpty
          ? formState.reporterName
          : (authUser?.displayName ?? ''),
    );
    _emailController = TextEditingController(
      text: formState.reporterEmail.isNotEmpty
          ? formState.reporterEmail
          : (authUser?.email ?? ''),
    );
    _selectedCategory = formState.category;
    _selectedSeverity = formState.severity;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    context.read<FeedbackFormBloc>().add(
          FeedbackUserDetailsUpdated(
            reporterName: _nameController.text,
            reporterEmail: _emailController.text,
            category: _selectedCategory,
            severity: _selectedSeverity,
          ),
        );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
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
            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            (_) => false,
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('New Feedback'),
          actions: [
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
                const StepProgressHeader(
                  currentStep: 1,
                  totalSteps: 3,
                  title: 'Reporter details',
                  subtitle:
                      'Tell us who is reporting and classify the feedback.',
                ),
                const SizedBox(height: AppSpacing.xl),
                FeedbackTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'Alex Rivera',
                  textInputAction: TextInputAction.next,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name.';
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
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    final text = value?.trim() ?? '';
                    if (text.isEmpty || !text.contains('@')) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: FeedbackCategory.values.map((category) {
                    return ChoiceChip(
                      label: Text(category.label),
                      selected: _selectedCategory == category,
                      onSelected: (_) {
                        setState(() => _selectedCategory = category);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'Severity',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: FeedbackSeverity.values.map((severity) {
                    return ChoiceChip(
                      label: Text(severity.label),
                      selected: _selectedSeverity == severity,
                      onSelected: (_) {
                        setState(() => _selectedSeverity = severity);
                      },
                    );
                  }).toList(),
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
      ),
    );
  }
}
