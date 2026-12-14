import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/navigation/smooth_page_route.dart';
import '../../core/theme/app_theme.dart';
import '../../logic/auth_bloc/auth_bloc.dart';
import '../../logic/feedback_form_bloc/feedback_form_bloc.dart';
import '../widgets/media_attachment_tile.dart';
import '../widgets/primary_button.dart';
import '../widgets/status_banner.dart';
import '../widgets/step_progress_header.dart';
import 'thank_you_screen.dart';

/// Step 3: Collects optional screenshots/images/videos and submits the entry.
class MediaCollectionScreen extends StatelessWidget {
  const MediaCollectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attach Media')),
      body: SafeArea(
        child: BlocConsumer<FeedbackFormBloc, FeedbackFormState>(
          listener: (context, state) {
            if (state.status == FeedbackFormStatus.submitted &&
                state.submittedEntry != null) {
              Navigator.of(context).pushAndRemoveUntil(
                SmoothPageRoute<void>(
                  builder: (_) => ThankYouScreen(entry: state.submittedEntry!),
                ),
                (route) => route.isFirst,
              );
            }
          },
          builder: (context, state) {
            final isBusy = state.status == FeedbackFormStatus.submitting ||
                state.status == FeedbackFormStatus.pickingMedia;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                const StepProgressHeader(
                  currentStep: 3,
                  totalSteps: 3,
                  title: 'Attach screenshots or video',
                  subtitle:
                      'Attached media is safely copied to Downloads/FeedbackCollector.',
                ),
                const SizedBox(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: _MediaSourceButton(
                        icon: Icons.photo_library_outlined,
                        label: 'Images',
                        onTap: isBusy
                            ? null
                            : () => context
                                .read<FeedbackFormBloc>()
                                .add(const FeedbackGalleryImagesRequested()),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _MediaSourceButton(
                        icon: Icons.photo_camera_outlined,
                        label: 'Camera',
                        onTap: isBusy
                            ? null
                            : () => context
                                .read<FeedbackFormBloc>()
                                .add(const FeedbackCameraCaptureRequested()),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _MediaSourceButton(
                        icon: Icons.videocam_outlined,
                        label: 'Video',
                        onTap: isBusy
                            ? null
                            : () => context
                                .read<FeedbackFormBloc>()
                                .add(const FeedbackVideoPickRequested()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                if (state.mediaPaths.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.collections_outlined,
                            size: 36,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'No media attached yet',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'You can still submit feedback without attachments.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: const Color(0xFF64748B)),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ...state.mediaPaths.map(
                    (path) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: MediaAttachmentTile(
                        filePath: path,
                        onRemove: () => context
                            .read<FeedbackFormBloc>()
                            .add(FeedbackMediaRemoved(path)),
                      ),
                    ),
                  ),
                if (state.failure != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  StatusBanner(message: state.failure!.message, isError: true),
                ],
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'Submit Feedback',
                  icon: Icons.check_rounded,
                  isLoading: state.status == FeedbackFormStatus.submitting,
                  onPressed: () {
                    final authState = context.read<AuthBloc>().state;
                    final ownerName = authState is AuthAuthenticated
                        ? authState.user.displayName
                        : 'Device Owner';
                    final ownerEmail = authState is AuthAuthenticated
                        ? authState.user.email
                        : 'owner@local.device';

                    context.read<FeedbackFormBloc>().add(
                          FeedbackSubmitted(
                            deviceOwnerName: ownerName,
                            deviceOwnerEmail: ownerEmail,
                          ),
                        );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MediaSourceButton extends StatelessWidget {
  const _MediaSourceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDisabled = onTap == null;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadii.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.md),
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.md),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Opacity(
            opacity: isDisabled ? 0.5 : 1.0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.secondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
