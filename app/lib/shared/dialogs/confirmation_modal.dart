import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:easy_localization/easy_localization.dart';

import 'package:msbx/extensions.dart';

import 'app_modal.dart';

Future<bool?> showConfirmationModal(
  BuildContext context, {
  required String title,
  String? description,
  Widget? icon,
  String? primaryButtonText,
  String? secondaryButtonText,
  ButtonStyle? primaryButtonStyle,
  ButtonStyle? secondaryButtonStyle,
}) {
  return showAppModal<bool?>(
    context,
    useSafeArea: true,
    constraints: const BoxConstraints(maxWidth: 400.0),

    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,

      children: [
        if (icon != null) ...[icon, const SizedBox(height: 12.0)],

        Text(
          title,
          textAlign: TextAlign.center,
          style: context.theme.textTheme.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ).padded(const EdgeInsets.symmetric(horizontal: 20.0)),

        const SizedBox(height: 12.0),

        if (description != null) ...[
          Text(
            description,
            style: context.theme.textTheme.bodyLarge?.copyWith(
              color: context.theme.colorScheme.outline,
            ),
          ).padded(const EdgeInsets.symmetric(horizontal: 20.0)),

          const SizedBox(height: 12.0),
        ],

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          spacing: 12.0,

          children: [
            FilledButton(
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop<bool>(true);
              },

              style:
                  primaryButtonStyle ??
                  context.theme.filledButtonTheme.style?.copyWith(
                    elevation: WidgetStateProperty.all(0.0),
                  ),

              child: Text(primaryButtonText ?? 'common.actions.confirm'.tr()),
            ).expand(),
            ElevatedButton(
              onPressed: () {
                Navigator.of(context, rootNavigator: true).pop<bool>(false);
              },

              style:
                  secondaryButtonStyle ??
                  context.theme.elevatedButtonTheme.style?.copyWith(
                    elevation: WidgetStateProperty.all(0.0),
                  ),

              child: Text(secondaryButtonText ?? 'common.actions.cancel'.tr()),
            ).expand(),
          ],
        ).padded(const EdgeInsets.symmetric(horizontal: 20.0)),
      ],
    ),
  );
}
