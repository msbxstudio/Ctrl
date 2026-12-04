import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:easy_localization/easy_localization.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:material_symbols_icons/symbols.dart';

import 'package:msbx/config.dart';
import 'package:msbx/extensions.dart';
import 'package:msbx/widgets.dart';

import 'package:ctrl/app/router.dart';
import 'package:ctrl/core/helpers.dart';
import 'package:ctrl/features/home.dart';
import 'package:ctrl/features/level.dart';
import 'package:ctrl/features/settings.dart';
import 'package:ctrl/shared/widgets.dart';

import 'home_page_error.dart';
import 'home_page_skeleton.dart';

final class HomePage extends ConsumerStatefulWidget {
  ///
  const new({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() {
    return _HomePageState();
  }
}

final class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    final controller = ref.read(homeControllerProvider.notifier);
    final value = ref.watch(homeControllerProvider);

    return value.when(
      loading: () {
        return const HomePageSkeleton();
      },
      error: (err, _) {
        return HomePageError(
          onRetry: () async {
            await controller.refresh();
          },
          error: err,
        );
      },
      data: (state) {
        final HomeState(
          :player,
          :currentLevel,
          :solvedPuzzles,
          :averageTime,
        ) = state;

        final padding = EdgeInsets.symmetric(
          horizontal: responsiveHorizontalPadding(context),
        );

        return Scaffold(
          appBar: TopAppBar(
            centerTitle: false,

            title: Padding(
              padding: padding.copyWith(right: 0.0),
              child: Text('home.greeting'.tr(namedArgs: {'name': player.name})),
            ),

            trailing: Padding(
              padding: padding.copyWith(left: 0.0),
              child: NavigationButton(
                onPressed: () async {
                  await ref
                      .read(routerProvider)
                      .push<bool>(SettingsPage.routePath);

                  await controller.refresh();
                },

                tooltip: 'settings.title'.tr(),
                child: const Icon(LucideIcons.settings),
              ),
            ),
          ),

          body: SafeArea(
            minimum: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 12.0,
            ),

            child: RefreshIndicator.adaptive(
              onRefresh: () async {
                await controller.refresh();
              },

              child: FillScrollView(
                child:
                    Column(
                          children: [
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,

                              children: [
                                _buildHero(
                                  currentLevel: currentLevel,
                                  solvedPuzzles: solvedPuzzles,
                                ),

                                Row(
                                  spacing: 12.0,
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: () async {
                                        await ref
                                            .read(routerProvider)
                                            .push(LevelsPage.routePath)
                                            .then((_) {
                                              return controller.refresh();
                                            });
                                      },

                                      icon: const Icon(LucideIcons.grip),
                                      label: Text('levels.title'.tr()),
                                    ).expand(),

                                    FilledButton.icon(
                                      onPressed: currentLevel == null
                                          ? null
                                          : () async {
                                              await ref
                                                  .read(routerProvider)
                                                  .push(
                                                    LevelPage.routePath
                                                        .replaceFirst(
                                                          ':id',
                                                          '${currentLevel.id}',
                                                        ),
                                                  )
                                                  .then((_) {
                                                    return controller.refresh();
                                                  });
                                            },

                                      icon: const Icon(LucideIcons.play),
                                      label: Text('home.buttons.play'.tr()),
                                    ).expand(),
                                  ],
                                ),
                              ].divide(const SizedBox(height: 12.0)),
                            ).expand(),

                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              spacing: 12.0,

                              children: [
                                _buildMetric(
                                  icon: Symbols.timer,
                                  highlight: false,

                                  label: 'home.metrics.avg_time'.tr(),
                                  value: formatDuration(averageTime),
                                ).expand(),

                                _buildMetric(
                                  icon: Symbols.local_fire_department,
                                  highlight: true,

                                  label: 'home.metrics.streak'.tr(),
                                  value: 'home.metrics.days'.tr(
                                    namedArgs: {
                                      'count': '${player.streakDays}',
                                    },
                                  ),
                                ).expand(),
                              ],
                            ),
                          ],
                        )
                        .constrained(
                          maxWidth: Breakpoints.small,
                        )
                        .centered(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget card({
    required Widget child,
    double radius = 12.0,
    double insets = 12.0,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: context.theme.colorScheme.outlineVariant.withValues(alpha: 0.1),
        border: Border.all(
          color: context.theme.colorScheme.outlineVariant.withValues(
            alpha: 0.5,
          ),
        ),
        borderRadius: BorderRadius.circular(radius),
      ),
      padding: EdgeInsets.all(insets),

      child: child,
    );
  }

  Widget _buildHero({
    required Level? currentLevel,
    required int solvedPuzzles,
  }) {
    return card(
      insets: 20.0,

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4.0,

        children: [
          Row(
            spacing: 8.0,
            children: [
              Icon(
                TablerIcons.circle_filled,
                size: 12.0,
                color: context.theme.colorScheme.primary,
              ),
              Text(
                (currentLevel == null
                        ? 'home.status.completed'
                        : currentLevel.sortOrder == 1
                        ? 'home.status.inactive'
                        : 'home.status.active')
                    .tr(),
                style: context.theme.textTheme.labelMedium?.copyWith(
                  color: context.theme.colorScheme.outline,
                ),
              ),
            ],
          ).padded(const EdgeInsets.only(bottom: 12.0)),

          Text(
            (currentLevel == null
                    ? 'home.journey.completed'
                    : currentLevel.sortOrder == 1
                    ? 'home.journey.start'
                    : 'home.journey.continue')
                .tr(),
            textAlign: TextAlign.start,
            style: context.theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: context.theme.colorScheme.outline,
            ),
          ),
          Text(
            currentLevel == null
                ? 'home.completed'.tr()
                : 'levels.label'.tr(
                    namedArgs: {'id': '${currentLevel.sortOrder}'},
                  ),
            textAlign: TextAlign.start,
            style: context.theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),

          const Separator(),

          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('home.progress.title'.tr()),
              Text(
                'home.progress.puzzles_solved'.tr(
                  namedArgs: {'count': '$solvedPuzzles'},
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetric({
    required IconData icon,
    required String label,
    required String value,
    bool highlight = false,
  }) {
    return card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4.0,

        children: [
          Icon(
            icon,
            color: context.theme.colorScheme.outline,
          ).padded(const EdgeInsets.only(bottom: 4.0)),
          Text(
            label,
            style: context.theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: context.theme.colorScheme.outline,
            ),
          ),
          Text(
            value,
            style: context.theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w900,
              color: highlight
                  ? context.theme.colorScheme.primary
                  : context.theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  String formatDuration(int milliseconds) {
    final duration = Duration(milliseconds: milliseconds);

    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');

    return '$minutes:$seconds';
  }
}
