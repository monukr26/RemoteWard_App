import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/feedback_text_field.dart';
import '../widgets/primary_button.dart';
import '../widgets/step_progress_header.dart';
import 'media_collection_screen.dart';

/// Step 2: Captures bug title, detailed description, and reproduction steps.
class BugDescriptionScreen extends StatefulWidget {
  const BugDescriptionScreen({super.key});

  @override
  State<BugDescriptionScreen> createState() => _BugDescriptionScreenState();
}

class _BugDescriptionScreenState extends State<BugDescriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _stepsController;

  @override
  void initState() {
    super.initState();
    final state = context.read<FeedbackFormBloc>().state;
    _titleController = TextEditingController(text: state.title);
    _descriptionController = TextEditingController(text: state.description);
    _stepsController = TextEditingController(text: state.stepsToReproduce);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _stepsController.dispose();
    super.dispose();
  }

  void _onContinue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    context.read<FeedbackFormBloc>().add(
          FeedbackBugDescriptionUpdated(
            title: _titleController.text,
            description: _descriptionController.text,
            stepsToReproduce: _stepsController.text,
          ),
        );

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const MediaCollectionScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Issue Details')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              const StepProgressHeader(
                currentStep: 2,
                totalSteps: 3,
                title: 'Describe the issue',
                subtitle:
                    'Provide a clear summary and how our team can reproduce it.',
              ),
              const SizedBox(height: AppSpacing.xl),
              FeedbackTextField(
                controller: _titleController,
                label: 'Summary Title',
                hint: 'e.g., Checkout screen freezes after tapping Pay',
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (value == null || value.trim().length < 4) {
                    return 'Please provide a summary of at least 4 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              FeedbackTextField(
                controller: _descriptionController,
                label: 'Detailed Description',
                hint: 'Describe expected vs. actual behavior...',
                maxLines: 5,
                validator: (value) {
                  if (value == null || value.trim().length < 10) {
                    return 'Please provide at least 10 characters of detail.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),
              FeedbackTextField(
                controller: _stepsController,
                label: 'Steps to Reproduce (Optional)',
                hint: '1. Open app\n2. Tap submit\n3. Observe error',
                maxLines: 4,
              ),
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: 'Continue to Media',
                icon: Icons.arrow_forward_rounded,
                onPressed: _onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
