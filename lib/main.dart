import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/service_locator.dart';
import 'core/observers/app_bloc_observer.dart';
import 'core/theme/app_theme.dart';
import 'logic/auth_bloc/auth_bloc.dart';
import 'logic/feedback_form_bloc/feedback_form_bloc.dart';
import 'presentation/screens/login_screen.dart';
import 'presentation/screens/user_details_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Bloc.observer = const AppBlocObserver();

  try {
    await Firebase.initializeApp();
  } catch (e, stackTrace) {
    developer.log(
      'Firebase initialization skipped or incomplete. '
      'Ensure google-services.json is configured for production auth.',
      name: 'main',
      error: e,
      stackTrace: stackTrace,
    );
  }

  await setupServiceLocator();

  runApp(const FeedbackCollectorApp());
}

/// Root application widget wiring global BLoCs and Material 3 theme.
class FeedbackCollectorApp extends StatelessWidget {
  const FeedbackCollectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => sl<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        BlocProvider<FeedbackFormBloc>(
          create: (_) => sl<FeedbackFormBloc>(),
        ),
      ],
      child: MaterialApp(
        title: 'User Feedback Collector',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: BlocBuilder<AuthBloc, AuthState>(
          builder: (context, state) {
            if (state is AuthAuthenticated) {
              return const UserDetailsScreen();
            }
            return const LoginScreen();
          },
        ),
      ),
    );
  }
}
