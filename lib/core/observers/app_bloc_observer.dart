import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

/// Global [BlocObserver] providing structured lifecycle, transition, and error logs.
final class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  static const String _loggerName = 'AppBlocObserver';

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    developer.log(
      'onCreate(${bloc.runtimeType})',
      name: _loggerName,
    );
  }

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    developer.log(
      'onEvent(${bloc.runtimeType}, event: ${event.runtimeType})',
      name: _loggerName,
    );
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    developer.log(
      'onChange(${bloc.runtimeType}, '
      'current: ${change.currentState.runtimeType} -> '
      'next: ${change.nextState.runtimeType})',
      name: _loggerName,
    );
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    developer.log(
      'onTransition(${bloc.runtimeType}, '
      'event: ${transition.event.runtimeType}, '
      '${transition.currentState.runtimeType} -> '
      '${transition.nextState.runtimeType})',
      name: _loggerName,
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    developer.log(
      'onError(${bloc.runtimeType})',
      name: _loggerName,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    developer.log(
      'onClose(${bloc.runtimeType})',
      name: _loggerName,
    );
    super.onClose(bloc);
  }
}
