import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:notepad/core/constants/ui_constants.dart';
import 'package:notepad/core/theme/app_colors.dart';
import 'package:notepad/features/home/home_constants.dart';
import 'package:notepad/features/search/search_constants.dart';
import 'package:notepad/core/extensions/context_extensions.dart';

// Friendly empty state shown when there are no notes to display.
class HomeEmptyState extends StatelessWidget {
  const HomeEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Lottie.asset(
            'assets/lotties/Ai_Robot.json',
            height: HomeConstants.noteCardPreviewHeight,
            repeat: true,
            frameRate: const FrameRate(60),
            addRepaintBoundary: true,
            renderCache: RenderCache.drawingCommands,
            filterQuality: FilterQuality.medium,
          ),
          const SizedBox(height: UIConstants.paddingS),
          Text(
            'It’s awfully quiet in here',
            textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: HomeConstants.noteCardPreviewTitleFontSize,
                fontWeight: FontWeight.w700,
                color: context.isDark
                  ? AppColors.contentPrimaryDark.withValues(alpha: 0.9)
                  : AppColors.contentPrimaryLight.withValues(alpha: 0.87),
              letterSpacing: HomeConstants.noteEmptyStateTitleLetterSpacing,
            ),
          ),
          const SizedBox(height: UIConstants.paddingSM),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SearchConstants.emptyHorizontalPadding,
            ),
            child: Text(
              'Feed me some notes so I can keep them safe for you.',
              textAlign: TextAlign.center,
              style: GoogleFonts.roboto(
                fontSize: HomeConstants.noteEmptyStateBodyFontSize,
                fontWeight: FontWeight.w400,
                color: AppColors.contentSecondaryDark,
                height: HomeConstants.noteEmptyStateBodyLineHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
