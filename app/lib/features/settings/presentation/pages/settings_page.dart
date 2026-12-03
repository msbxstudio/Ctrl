import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:msbx/extensions.dart';
import 'package:msbx/widgets.dart';

import 'package:ctrl/core/helpers.dart';
import 'package:ctrl/features/player.dart';
import 'package:ctrl/features/settings.dart';
import 'package:ctrl/shared/widgets.dart';

import 'settings_page_error.dart';
import 'settings_page_skeleton.dart';

final class SettingsPage extends ConsumerStatefulWidget {
  const new({super.key});

  static const routePath = '/settings';

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _SettingsPageState();
  }
}

final class _SettingsPageState extends ConsumerState<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final controller = ref.read(settingsControllerProvider.notifier);
    final value = ref.watch(settingsControllerProvider);

    return value.when(
      skipLoadingOnRefresh: true,
      skipLoadingOnReload: true,

      loading: () {
        return const SettingsPageSkeleton();
      },

      error: (err, _) {
        return SettingsPageError(
          onRetry: () async {
            await controller.refresh();
          },
          error: err,
        );
      },

      data: (state) {
        final SettingsState(
          :player,
          :language,
          :allowSoundEffects,
          :legalOptions,
          :donationOptions,
        ) = state;

        final padding = EdgeInsets.symmetric(
          horizontal: responsiveHorizontalPadding(context),
        );

        return Scaffold(
          appBar: TopAppBar(
            centerTitle: false,

            title: Padding(
              padding: padding.copyWith(
                left: padding.left + 44.0 + 16.0,
                right: 0.0,
              ),
              child: Text('settings.title'.tr()),
            ),

            leading: Padding(
              padding: padding.copyWith(right: 0.0),
              child: NavigationButton<bool>.back(
                tooltip: 'common.actions.back'.tr(),
                rootNavigator: true,
                result: false,
              ),
            ),
          ),

          body: SafeArea(
            child: RefreshIndicator.adaptive(
              onRefresh: () async {
                await controller.refresh();
              },

              child: ListView(
                padding: padding.copyWith(top: 12.0, bottom: 12.0),

                children: [
                  SettingsSection(
                    title: 'settings.sections.account'.tr(),
                    actions: [
                      SettingOption.tile(
                        onPressed: () async {
                          final name = await showChangeNameSheet(
                            context,
                            initialValue: player.name,
                          );

                          if (name == null) return;
                          if (name == player.name) return;

                          await controller.updatePlayerName(
                            context,
                            name: name,
                          );
                        },

                        title: 'settings.account.change_username'.tr(),
                        trailing: Text(player.name),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28.0),

                  SettingsSection(
                    title: 'settings.sections.preferences'.tr(),
                    actions: [
                      SettingOption.tile(
                        onPressed: () async {
                          final lang = await showPickLanguageSheet(
                            context,
                            initialValue: language,
                          );

                          if (lang == null) return;

                          await controller.updateLanguage(
                            context,
                            language: language,
                          );
                        },

                        title: 'settings.preferences.language'.tr(),
                        trailing: Text(language.labelKey.tr()),
                      ),
                      SettingOption.toggle(
                        onChanged: (value) async {
                          await controller.updateAllowSoundEffects(
                            context,
                            allow: value,
                          );
                        },

                        title: 'settings.preferences.sound_effects'.tr(),
                        value: allowSoundEffects,
                      ),
                    ],
                  ),

                  const SizedBox(height: 24.0),

                  SettingsSection(
                    title: 'settings.sections.privacy'.tr(),
                    actions: legalOptions
                        .map(
                          (e) => SettingOption.link(
                            uri: Uri.parse(e.source),
                            title: e.key.tr(),
                          ),
                        )
                        .toList(),
                  ),

                  const SizedBox(height: 24.0),

                  SettingsSection(
                    title: 'settings.sections.donations'.tr(),
                    actions: donationOptions
                        .map(
                          (e) => SettingOption.tile(
                            onPressed: () async {
                              await controller.donate(
                                context,
                                productCode: e.code,
                              );
                            },

                            leading: SvgPicture.asset(
                              e.picture,
                              width: 20.0,
                              height: 20.0,
                            ),
                            trailing: Text(
                              e.price ?? '—',
                            ),

                            title: e.key.tr(),
                            showIcon: false,
                          ),
                        )
                        .toList(),
                  ),

                  const Separator(verticalIndent: 24.0),

                  ...[
                    Text('settings.sections.danger_zone'.tr()),
                    FilledButton.tonal(
                      onPressed: () async {
                        final confirm = await showResetAppDialog(context);

                        if (confirm != true) return;

                        await controller.eraseData(context);
                      },

                      child: Text('settings.reset.action'.tr()),
                    ),
                  ].divide(const SizedBox(height: 8.0)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
