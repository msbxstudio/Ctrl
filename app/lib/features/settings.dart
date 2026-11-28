// ---------------------------------------------------------------------------
// Domain
// ---------------------------------------------------------------------------
export 'settings/domain/entities/preferences.dart';

export 'settings/domain/enums/app_language.dart';

export 'settings/domain/repos/preferences_repository.dart';

// ---------------------------------------------------------------------------
// Data
// ---------------------------------------------------------------------------
export 'settings/data/datasources/shared_preferences_datasource_impl.dart';
export 'settings/data/datasources/shared_preferences_datasource.dart';

export 'settings/data/models/preferences_model.dart';

export 'settings/data/repos/preferences_repository_impl.dart';

// ---------------------------------------------------------------------------
// Presentation
// ---------------------------------------------------------------------------
export 'settings/presentation/actions/reset_app.dart';

export 'settings/presentation/controllers/settings_controller.dart';

export 'settings/presentation/modals/pick_language.dart';
export 'settings/presentation/modals/reset_app.dart';

export 'settings/presentation/notifiers/preferences_notifier.dart';

export 'settings/presentation/pages/settings_page.dart';

export 'settings/presentation/providers/preferences_provider.dart';
export 'settings/presentation/providers/settings_provider.dart';

export 'settings/presentation/states/settings_state.dart';

export 'settings/presentation/types/donation_option.dart';
export 'settings/presentation/types/legal_option.dart';

export 'settings/presentation/widgets/section_card.dart';
export 'settings/presentation/widgets/setting_option.dart';
export 'settings/presentation/widgets/setting_section.dart';
