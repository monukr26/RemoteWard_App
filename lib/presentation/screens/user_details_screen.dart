import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/auth_bloc/auth_bloc.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/feedback_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/step_progress_header.dart';
import 'bug_description_screen.dart';
import 'login_screen.dart';

/// Step 1: Collects reporter name, email, and contact information.
class UserDetailsScreen extends StatefulWidget {
  const UserDetailsScreen({super.key});

  @override
  State<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends State<UserDetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;

  @override
  void initState() {
    super.initState();
    final formState = context.read<FeedbackFormBloc>().state;
    _nameController = TextEditingController(text: formState.userName);
    _emailController = TextEditingController(text: formState.userEmail);
    _contactController = TextEditingController(text: formState.userContact);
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
      MaterialPageRoute<void>(
        builder: (_) => const BugDescriptionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      ),
    );
  }
}
