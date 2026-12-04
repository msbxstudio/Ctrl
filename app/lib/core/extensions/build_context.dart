import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:go_router/go_router.dart';

/// Provides context-based navigation utilities for route transitions
/// and navigator stack operations.
///
/// Delegates declarative navigation to [GoRouter] and provides direct
/// access to [Navigator] for dismissing routes and modal surfaces.
extension BuildContextExtensions on BuildContext {
  /// Navigates to [location], replacing the current route stack with
  /// the routes configured for the destination.
  ///
  /// An optional [extra] object can be passed to the destination route.
  void go(String location, {Object? extra}) {
    GoRouter.of(this).go(location, extra: extra);
  }

  /// Pushes the route associated with [location] onto the navigation stack.
  ///
  /// An optional [extra] object can be passed to the destination route.
  /// Returns a future that completes with the result of the pushed route
  /// when it is popped.
  Future<T?> push<T extends Object?>(String location, {Object? extra}) {
    return GoRouter.of(this).push(location, extra: extra);
  }

  /// Replaces the topmost route with the route associated with [location],
  /// preserving its page identity.
  ///
  /// An optional [extra] object can be passed to the destination route.
  /// Returns a future that completes with the result of the replacement
  /// route when it is popped.
  Future<T?> replace<T>(String location, {Object? extra}) {
    return GoRouter.of(this).replace(location, extra: extra);
  }

  /// Pops the topmost route through the associated [GoRouter].
  ///
  /// The optional [result] is currently not forwarded to the router.
  void pop<T extends Object?>([T? result]) {
    GoRouter.of(this).pop();
  }

  /// Dismisses the topmost route of the selected [Navigator].
  ///
  /// Targets the root navigator by default. Set [rootNavigator] to
  /// `false` to target the nearest enclosing navigator instead.
  ///
  /// The optional [result] is returned to the caller awaiting the
  /// dismissed route.
  void close<T extends Object?>(T? result, {bool rootNavigator = true}) {
    Navigator.of(this, rootNavigator: rootNavigator).pop<T>(result);
  }
}
