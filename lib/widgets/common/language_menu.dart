import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/app_colors.dart';

/// Language selector used in the admin navbar and citizen portal.
class LanguageMenu extends StatelessWidget {
  const LanguageMenu({
    super.key,
    this.compact = false,
    this.light = false,
  });

  final bool compact;
  final bool light;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleProvider>();
    final foreground = light ? Colors.white : AppColors.inkSecondary;
    final background = light ? Colors.white.withValues(alpha: 0.1) : AppColors.surface;

    return PopupMenuButton<AppLanguage>(
      tooltip: locale.t('language'),
      offset: const Offset(0, 44),
      color: AppColors.surface,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: const BorderSide(color: AppColors.border),
      ),
      onSelected: locale.setLanguage,
      itemBuilder: (context) => AppLanguage.values.map((language) {
        final selected = language == locale.language;
        return PopupMenuItem<AppLanguage>(
          value: language,
          height: 46,
          child: Row(
            children: [
              Container(
                width: 28,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.indigoSoft : AppColors.canvasDeep,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  language.code.toUpperCase(),
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: selected ? AppColors.indigo : AppColors.inkMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      language.nativeName,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: AppColors.ink,
                      ),
                    ),
                    if (!compact)
                      Text(
                        language.englishName,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.inkMuted,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_rounded, size: 16, color: AppColors.indigo),
            ],
          ),
        );
      }).toList(),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 11,
          vertical: compact ? 7 : 9,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: light ? Colors.white.withValues(alpha: 0.16) : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.translate_rounded, size: 15, color: foreground),
            const SizedBox(width: 6),
            Text(
              locale.language.code.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.3,
                color: foreground,
              ),
            ),
            const SizedBox(width: 3),
            Icon(Icons.expand_more_rounded, size: 15, color: foreground),
          ],
        ),
      ),
    );
  }
}
