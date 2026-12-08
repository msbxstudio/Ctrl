import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:msbx/extensions.dart';

final class SectionCard extends ConsumerWidget {
  const new({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef _) {
    return Container(
      decoration: BoxDecoration(
        color: context.theme.cardColor,
        borderRadius: const BorderRadius.all(Radius.circular(12.0)),
        border: Border.all(
          color: context.theme.colorScheme.outline.withValues(alpha: 0.4),
        ),

        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 4.0,
            offset: const Offset(0.0, 2.0),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(12.0)),
        child: child,
      ),
    );
  }
}
