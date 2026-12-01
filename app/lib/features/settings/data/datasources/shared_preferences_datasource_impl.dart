import 'package:ctrl/features/settings.dart';
import 'package:msbx/exceptions.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Defines local persistence operations for user preferences.
final class SharedPreferencesDataSourceImpl
    implements SharedPreferencesDataSource {
  ///
  const new(this._prefs);

  ///
  final SharedPreferences _prefs;

  /// Retrieves locally stored preferences.
  ///
  /// Returns null if no preferences have been stored.
  @override
  Future<PreferencesModel?> get() {
    final language = _prefs.getString('language');
    final allowSounds = _prefs.getBool('allow_sounds');

    return Future.value(
      language == null && allowSounds == null
          ? null
          : PreferencesModel(
              language: language == null
                  ? AppLanguage.en
                  : AppLanguage.fromDbValue(language),
              allowSounds: allowSounds ?? true,
            ),
    );
  }

  /// Saves the given preferences to local storage.
  @override
  Future<void> save(PreferencesModel model) async {
    final map = model.toMap();

    final languageSaved = await _prefs.setString(
      'language',
      map['language'] as String,
    );
    final soundsSaved = await _prefs.setBool(
      'allow_sounds',
      map['allow_sounds'] as bool,
    );

    if (!languageSaved || !soundsSaved) {
      throw const UnknownException('errors.settings.save');
    }
  }

  /// Removes locally stored preferences.
  @override
  Future<void> delete() async {
    final language = await _prefs.remove('language');
    final sounds = await _prefs.remove('allow_sounds');
    if (!language || !sounds) {
      throw const UnknownException('errors.settings.save');
    }
  }

  @override
  Future<void> reset() =>
      save(PreferencesModel.fromEntity(const Preferences.defaults()));
}
