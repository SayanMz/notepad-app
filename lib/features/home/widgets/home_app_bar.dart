import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:notepad/core/constants/ui_constants.dart';
import 'package:notepad/core/database/app_settings_repository.dart';
import 'package:notepad/core/extensions/context_extensions.dart';
import 'package:notepad/core/services/ui_management/app_router.dart';
import 'package:notepad/core/services/ui_management/scaffold_messenger_notifier.dart';
import 'package:notepad/core/services/ui_management/theme_fader.dart';
import 'package:notepad/features/home/controllers/auth_controller.dart';
import 'package:notepad/features/home/home_constants.dart';
import 'package:notepad/features/search/search_page.dart';
import 'package:notepad/features/trash/recycle_page.dart';

// Top home bar with search, trash, theme toggle, and drawer access.
class HomeAppBar extends StatelessWidget {
  const HomeAppBar({super.key, required this.onOpenDrawer});
  final VoidCallback onOpenDrawer;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return SliverAppBar(
      floating: true,
      stretch: true,
      snap: true,
      automaticallyImplyLeading: false,
      actions: const [SizedBox.shrink()],
      scrolledUnderElevation: HomeConstants.appBarScrolledUnderElevation,
      surfaceTintColor: HomeConstants.appBarSurfaceTint,
      backgroundColor: context.theme.scaffoldBackgroundColor,
      flexibleSpace: LayoutBuilder(
        builder: (context, constraints) {
          final topPadding = context.topPadding;
          final standardHeight = kToolbarHeight + topPadding;

          final double overscrollDelta = constraints.maxHeight - standardHeight;

          final double stretchProgress =
              (overscrollDelta / HomeConstants.appBarOverscrollThreshold).clamp(
                0.0,
                1.0,
              );

          final double toolbarOpacity = (1.0 - (stretchProgress * 2.0)).clamp(
            0.0,
            1.0,
          );
          final double largeTitleOpacity = ((stretchProgress - 0.5) * 2.0)
              .clamp(0.0, 1.0);

          return Stack(
            children: [
              Opacity(
                opacity: toolbarOpacity,
                child: IgnorePointer(
                  ignoring: toolbarOpacity == 0.0,
                  child: SizedBox(
                    height: kToolbarHeight,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            ThemeFader.captureAndFade(
                              context: context,
                              executeThemeSwap: () async {
                                final currentIsDark =
                                    appSettingsRepository.settings.isDarkMode;
                                await appSettingsRepository.update(
                                  appSettingsRepository.settings.copyWith(
                                    isDarkMode: !currentIsDark,
                                  ),
                                );
                                appSettingsRepository.themeRevision.value++;
                              },
                            );
                          },
                          icon: Icon(Icons.light, color: colorScheme.onSurface),
                        ),
                        const SizedBox(width: UIConstants.paddingSM),
                        Text(
                          'Notepad',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: HomeConstants.appBarTitleFontSize,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: Icon(
                            Icons.search,
                            size: UIConstants.iconMD,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            uiNotifier.clearSnackBars();
                            await Navigator.push(
                              context,
                              AppRouter.sharedAxis(const SearchPage()),
                            );
                          },
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.restore_from_trash,
                            size: UIConstants.iconMD,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onPressed: () async {
                            uiNotifier.clearSnackBars();
                            await Navigator.push(
                              context,
                              AppRouter.slide(const RecyclePage()),
                            );
                          },
                        ),
                        ListenableBuilder(
                          listenable: authController,
                          builder: (context, _) {
                            final avatarBytes =
                                appSettingsRepository.settings.userAvatarBytes;

                            return IconButton(
                              icon: avatarBytes != null
                                  ? Container(
                                      padding: const EdgeInsets.all(
                                        1.5,
                                      ), // Ring thickness
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: colorScheme.outlineVariant
                                              .withValues(alpha: 0.6),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: CircleAvatar(
                                        backgroundImage: MemoryImage(
                                          avatarBytes,
                                        ),
                                        radius: 13,
                                        backgroundColor: Colors.transparent,
                                      ),
                                    )
                                  : const Icon(Icons.account_circle_outlined),
                              color: colorScheme.onSurfaceVariant,
                              onPressed: onOpenDrawer,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              Opacity(
                opacity: largeTitleOpacity,
                child: IgnorePointer(
                  ignoring: largeTitleOpacity == 0.0,
                  child: SafeArea(
                    child: Container(
                      alignment: Alignment.bottomCenter,
                      padding: const EdgeInsets.only(
                        bottom: HomeConstants.appBarExpandedBottomPadding,
                      ),
                      child: Text(
                        'Notepad',
                        style: TextStyle(
                          fontSize: HomeConstants.appBarExpandedTitleFontSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.5,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
