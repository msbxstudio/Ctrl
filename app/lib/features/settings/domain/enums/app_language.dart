import 'package:msbx/exceptions.dart';

enum AppLanguage {
  ///
  es,

  ///
  en,

  /// French.
  fr,

  /// German.
  de,

  /// Japanese.
  ja;

  /// Localization key for this language's display name.
  String get labelKey => 'settings.languages.$name';

  static AppLanguage fromDbValue(String value) {
    return switch (value.toUpperCase()) {
      'ES' => AppLanguage.es,
      'EN' => AppLanguage.en,
      'FR' => AppLanguage.fr,
      'DE' => AppLanguage.de,
      'JA' => AppLanguage.ja,
      _ => throw const ValidationException('errors.settings.language'),
    };
  }

  String toDbValue() {
    return switch (this) {
      es => 'ES',
      en => 'EN',
      fr => 'FR',
      de => 'DE',
      ja => 'JA',
    };
  }
}
