import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents the outcome of an imperative asynchronous operation.
///
/// Encapsulates loading, data, and error states independently of the
/// state managed by a feature controller.
typedef MutationValue<T> = AsyncValue<T>;

/// Manages the asynchronous state of an imperative operation.
///
/// Intended for tracking transient operations such as form submissions,
/// data mutations, or user-triggered asynchronous actions.
///
/// The provider state is automatically disposed when no longer observed.
typedef MutationProvider<T> = AutoDisposeStateProvider<MutationValue<T>>;

/// Exposes a repository as a dependency within the provider graph.
///
/// Decouples consumers from concrete repository implementations and
/// supports dependency substitution through provider overrides.
///
/// The provider state is automatically disposed when no longer observed.
/// Resource cleanup must be registered explicitly when required.
typedef RepositoryProvider<T> = AutoDisposeProvider<T>;

/// Defines a controller responsible for managing asynchronous feature state.
///
/// Implementations initialize and manage a state of type [S], exposing
/// its asynchronous transitions through [AsyncValue].
///
/// The controller lifecycle is managed by its associated provider.
typedef Controller<S> = AutoDisposeAsyncNotifier<S>;

/// Exposes a controller responsible for managing asynchronous feature state.
///
/// Encapsulates state initialization, transitions, and operations behind
/// a notifier-based interface.
///
/// The controller and its state are automatically disposed when no
/// longer observed.
typedef ControllerProvider<C extends Controller<S>, S> =
    AutoDisposeAsyncNotifierProvider<C, S>;

/// Defines a parameterized controller for managing asynchronous feature state.
///
/// Each distinct argument of type [A] identifies an independent
/// controller instance responsible for managing a state of type [S].
///
/// The controller lifecycle is managed by its associated family provider.
typedef FamilyController<S, A> = AutoDisposeFamilyAsyncNotifier<S, A>;

/// Defines a parameterized provider for asynchronous feature controllers.
///
/// Each distinct argument of type [A] identifies an independent
/// controller instance with its own state of type [S] and lifecycle.
///
/// Arguments must provide consistent equality and hash code
/// implementations to ensure stable provider identity.
///
/// Each instance is automatically disposed when no longer observed.
typedef FamilyControllerProvider<C extends FamilyController<S, A>, S, A> =
    AutoDisposeAsyncNotifierProviderFamily<C, S, A>;
