import 'package:material_ui/material_ui.dart';
import 'package:notepad/core/constants/animation_constants.dart';
import 'package:notepad/core/constants/ui_constants.dart';
import 'package:notepad/core/database/app_data.dart';
import 'package:notepad/core/extensions/context_extensions.dart';
import 'package:notepad/core/extensions/timestamp_formatter.dart';
import 'package:notepad/core/services/note_preview_util.dart';
import 'package:notepad/features/home/home_constants.dart';

/// Note card that shows the title, edit time, preview text, and selection state.
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.index,
    required this.note,
    required this.isSelectionMode,
    required this.isVaporizing,
    required this.onTap,
    required this.onLongPress,
    required this.onPin,
    required this.isSelected,
    required this.colorNotifier,
    required this.maxPreviewLines,
  });

  final int index;
  final NotesSection note;
  final bool isSelectionMode;
  final bool isSelected;
  final bool isVaporizing;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onPin;
  final ValueNotifier<int> colorNotifier;
  final int maxPreviewLines;

  @override
  Widget build(BuildContext context) {
    final screenWidth = context.screenSize.width;

    final List<PreviewLine> cachedLines = note.getPreview(
      HomeConstants.noteCardPreviewFetchLimit,
    );

    final regularTextWidgets = cachedLines
        .where((line) => !line.isList)
        .take(maxPreviewLines)
        .map((line) => _NotePreviewLine(line: line.text, width: screenWidth));

    final checklistItems = cachedLines
        .where((line) => line.isList)
        .map((line) => line.text)
        .take(maxPreviewLines)
        .toList();

    // Dynamically builds card content by conditionally stacking text lines and checklist items
    final List<Widget> cardPreviewElements = [
      if (regularTextWidgets.isNotEmpty)
        Flexible(
          fit: FlexFit.loose,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [...regularTextWidgets],
          ),
        ),

      if (checklistItems.isNotEmpty)
        const SizedBox(height: UIConstants.paddingXS),

      if (checklistItems.isNotEmpty)
        _ChecklistPreviewGroup(
          items: checklistItems,
          isSelectionMode: isSelectionMode,
        ),
    ];

    final bool showAsSelected = isSelectionMode && isSelected;

    return AnimatedScale(
      scale: isVaporizing ? 0.0 : (showAsSelected ? 0.96 : 1.0),
      duration: AnimationConstants.medium,
      curve: Curves.easeInBack,
      child: AnimatedOpacity(
        opacity: isVaporizing ? 0.0 : 1.0,
        duration: AnimationConstants.fast,
        child: AnimatedContainer(
          duration: AnimationConstants.medium,
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(vertical: UIConstants.paddingXXS),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(UIConstants.radiusMD),
            boxShadow: showAsSelected
                ? [
                    BoxShadow(
                      color: context.colorScheme.primary.withValues(
                        alpha: 0.15,
                      ),
                      blurRadius: UIConstants.paddingMD,
                      offset: const Offset(0, UIConstants.paddingXS),
                    ),
                  ]
                : [],
            border: Border.all(
              color: showAsSelected
                  ? context.colorScheme.primary.withValues(alpha: 0.6)
                  : Colors.transparent,
              width: HomeConstants.selectionBorderWidth,
            ),
          ),
          child: Card(
            clipBehavior: Clip.antiAlias,
            margin: EdgeInsets.zero,
            elevation: showAsSelected ? 0 : UIConstants.elevationLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(UIConstants.radiusMD),
              side: showAsSelected
                  ? BorderSide(
                      color: context.colorScheme.primary.withValues(alpha: 0.6),
                      width: HomeConstants.selectionBorderWidth,
                    )
                  : BorderSide.none,
            ),
            child: InkWell(
              borderRadius: BorderRadius.zero,
              onTap: onTap,
              onLongPress: onLongPress,
              child: Padding(
                padding: const EdgeInsets.all(UIConstants.paddingLG),
                child: Stack(
                  children: [
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: UIConstants.paddingXS,
                      child: ListenableBuilder(
                        listenable: colorNotifier,
                        builder: (context, child) {
                          return RepaintBoundary(
                            child: AnimatedContainer(
                              duration: AnimationConstants.medium,
                              decoration: BoxDecoration(
                                color: !context.isDark
                                    ? note.cardColor
                                    : note.cardColor.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(
                                  UIConstants.paddingXXS,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        left: UIConstants.paddingMD,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AnimatedSize(
                                duration: AnimationConstants.snappy,
                                curve: Curves.fastOutSlowIn,
                                child: isSelectionMode
                                    ? ClipRect(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            right: UIConstants.paddingMD,
                                          ),
                                          child: Icon(
                                            showAsSelected
                                                ? Icons.check_circle
                                                : Icons.radio_button_unchecked,
                                            key: ValueKey(showAsSelected),
                                            color: showAsSelected
                                                ? context.colorScheme.primary
                                                      .withValues(alpha: 0.6)
                                                : Colors.grey,
                                          ),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                              Expanded(
                                child: AnimatedPadding(
                                  duration: AnimationConstants.extraSlow,
                                  curve: const Interval(
                                    0.5,
                                    1.0,
                                    curve: Curves.easeOutCubic,
                                  ),
                                  padding: EdgeInsets.only(
                                    left: isSelectionMode
                                        ? 0.0
                                        : UIConstants.paddingXS,
                                  ),
                                  child: Text(
                                    note.displayTitle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize:
                                          HomeConstants.noteCardTitleFontSize,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (note.isPinned)
                                    IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      style: const ButtonStyle(
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      icon: Icon(
                                        Icons.push_pin,
                                        size: UIConstants.iconSM,
                                        color: context.colorScheme.primary
                                            .withValues(alpha: 0.8),
                                      ),
                                      onPressed: isSelectionMode ? null : onPin,
                                    ),
                                  if (!isSelectionMode) ...[
                                    const SizedBox(
                                      width: UIConstants.paddingMD,
                                    ),
                                    ReorderableDragStartListener(
                                      index: index,
                                      child: Icon(
                                        Icons.drag_handle,
                                        color: Colors.grey.withValues(
                                          alpha: 0.6,
                                        ),
                                        size: UIConstants.iconMD,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: UIConstants.paddingS),
                          Text(
                            'Edited: ${note.updatedAt.format(showYear: false)}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: HomeConstants.noteCardEditedFontSize,
                            ),
                          ),
                          const SizedBox(height: UIConstants.paddingSM),
                          ...cardPreviewElements,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChecklistPreviewGroup extends StatelessWidget {
  final List<String> items;
  final bool isSelectionMode;

  const _ChecklistPreviewGroup({
    required this.items,
    required this.isSelectionMode,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: UIConstants.paddingXS),
      child: NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          return true;
        },
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: isSelectionMode
              ? NeverScrollableScrollPhysics()
              : const ClampingScrollPhysics(),

          child: Row(
            children: items
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(
                      right: UIConstants.paddingSM,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: UIConstants.paddingSM,
                        vertical: UIConstants.paddingXS,
                      ),
                      decoration: BoxDecoration(
                        color: context.colorScheme.primary.withValues(
                          alpha: 0.08,
                        ),
                        borderRadius: BorderRadius.circular(
                          UIConstants.radiusMD,
                        ),
                        border: Border.all(
                          color: context.colorScheme.primary.withValues(
                            alpha: 0.2,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: UIConstants.iconXS,
                            color: context.colorScheme.primary.withValues(
                              alpha: 0.8,
                            ),
                          ),
                          const SizedBox(width: UIConstants.paddingXS),
                          Text(
                            item,
                            style: TextStyle(
                              fontSize: HomeConstants.noteCardChecklistFontSize,
                              color: context.isDark
                                  ? Colors.white70
                                  : Colors.black87,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
      ),
    );
  }
}

class _NotePreviewLine extends StatelessWidget {
  const _NotePreviewLine({required this.line, required this.width});
  final String line;
  final double width;

  @override
  Widget build(BuildContext context) {
    final displayText = line.trim();
    if (displayText.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: UIConstants.paddingXS),
      child: Text(
        displayText,
        maxLines: width > HomeConstants.noteListLargeDesktopBreakpoint
            ? HomeConstants.noteCardPreviewLargeDesktopLines
            : (width > HomeConstants.noteListCompactBreakpoint
                  ? HomeConstants.noteCardPreviewMidWidthLines
                  : HomeConstants.noteCardPreviewCompactWidthLines),
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.grey[700],
          fontSize: HomeConstants.noteCardPreviewFontSize,
          height: width > HomeConstants.noteListLargeDesktopBreakpoint
              ? HomeConstants.noteCardPreviewWideLineHeight
              : HomeConstants.noteCardPreviewRegularLineHeight,
        ),
      ),
    );
  }
}
