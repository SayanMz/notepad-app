import 'package:material_ui/material_ui.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:notepad/core/extensions/context_extensions.dart';
import 'package:notepad/core/theme/app_colors.dart';
import 'package:notepad/features/note/note_constants.dart';
import 'package:notepad/features/note/services/links/link_handler.dart';
import 'package:notepad/features/note/widgets/editor/draggable_floating_bar.dart';

// Rich text note editor with link detection, link actions, and clipboard/share support.
class NoteEditor extends StatefulWidget {
  const NoteEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    this.scrollController,
    this.scrollable = true,
    this.expands = true,
    this.showCursor = true,
  });

  final QuillController controller;
  final FocusNode focusNode;
  final ScrollController? scrollController;
  final bool scrollable;
  final bool expands;
  final bool showCursor;

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  bool get isDark => context.isDark;
  ColorScheme get colorScheme => context.colorScheme;
  ScrollController? _internalScrollController;
  late final NoteLinkHandler _linkHandler;

  ScrollController get _effectiveScrollController {
    return widget.scrollController ??
        (_internalScrollController ??= ScrollController());
  }

  TextStyle get _baseTextStyle => GoogleFonts.sourceSans3(
    fontSize: NoteConstants.editorFontSize,
    fontWeight: FontWeight.w400,
    height: NoteConstants.editorLineHeight,
    color: isDark
        ? NoteConstants.editorTextColorDark
        : NoteConstants.editorTextColor,
  );

  // Swallow default Quill popups so our custom floating menu takes over completely
  Future<LinkMenuAction> _handleLinkActionPicker(
    BuildContext context,
    String link,
    Node node,
  ) async {
    return LinkMenuAction.none;
  }

  @override
  void initState() {
    super.initState();
    _linkHandler = NoteLinkHandler();

    // Listen to cursor position changes & focus events
    widget.controller.addListener(_checkCursorForLink);
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant NoteEditor oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_checkCursorForLink);
      widget.controller.addListener(_checkCursorForLink);
      _checkCursorForLink();
    }

    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChange);
      widget.focusNode.addListener(_handleFocusChange);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_checkCursorForLink);
    widget.focusNode.removeListener(_handleFocusChange);
    _linkHandler.removeLinkPopup();
    _internalScrollController?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!widget.focusNode.hasFocus) {
      _linkHandler.removeLinkPopup();
    }
  }

  void _checkCursorForLink() {
    if (!mounted) return;

    if (!widget.focusNode.hasFocus) {
      _linkHandler.removeLinkPopup();
      return;
    }

    final selection = widget.controller.selection;
    // Dismiss menu if the user is making a multi-character highlight/selection
    if (!selection.isCollapsed) {
      _linkHandler.removeLinkPopup();
      return;
    }

    final style = widget.controller.getSelectionStyle();
    final linkAttr = style.attributes[Attribute.link.key];

    if (linkAttr != null && linkAttr.value != null) {
      final currentLink = linkAttr.value.toString();
      // Only rebuild and present the menu if navigating to a different link target
      if (_linkHandler.activeLink != currentLink) {
        _linkHandler.showHorizontalLinkMenu(context, currentLink, isDark);
      }
    } else {
      _linkHandler.removeLinkPopup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseTextStyle = _baseTextStyle;

    return QuillEditor(
      controller: widget.controller,
      focusNode: widget.focusNode,
      scrollController: _effectiveScrollController,
      config: QuillEditorConfig(
        scrollable: widget.scrollable,
        expands: widget.expands,
        showCursor: widget.showCursor,

        customStyleBuilder: (attribute) {
          if (attribute.key == Attribute.link.key && attribute.value != null) {
            return const TextStyle(
              color: Colors.blue,
              decoration: TextDecoration.underline,
            );
          }
          return const TextStyle();
        },

        linkActionPickerDelegate: _handleLinkActionPicker,

        contextMenuBuilder: (context, rawEditorState) {
          final anchors = rawEditorState.contextMenuAnchors;
          final items = rawEditorState.contextMenuButtonItems;
          final primaryAnchor = anchors.primaryAnchor;
          final initialOffset = Offset(primaryAnchor.dx - 110, primaryAnchor.dy - 56);
          final textColor = isDark
              ? AppColors.contentPrimaryDark
              : AppColors.contentPrimaryLight;

          return DraggableFloatingBar(
            initialOffset: initialOffset,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: context.screenSize.width - 16,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.linkPopupSurfaceDark
                      : AppColors.linkPopupSurfaceLight,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.linkPopupShadow,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 4, right: 2),
                        child: Icon(
                          Icons.drag_indicator,
                          size: 16,
                          color: AppColors.linkPopupSecondary,
                        ),
                      ),
                      for (final item in items)
                        TextButton(
                          onPressed: item.onPressed,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            AdaptiveTextSelectionToolbar.getButtonLabel(
                              context,
                              item,
                            ),
                            style: TextStyle(color: textColor),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },

        padding: const EdgeInsets.symmetric(
          horizontal: NoteConstants.editorHorizontalPadding,
        ),
        placeholder: 'Start typing your note...',

        customStyles: DefaultStyles(
          paragraph: DefaultTextBlockStyle(
            baseTextStyle,
            const HorizontalSpacing(0, 0),
            const VerticalSpacing(0, 0),
            const VerticalSpacing(0, 0),
            null,
          ),
          placeHolder: DefaultTextBlockStyle(
            baseTextStyle.copyWith(color: colorScheme.onSurfaceVariant),
            const HorizontalSpacing(0, 0),
            const VerticalSpacing(0, 0),
            const VerticalSpacing(0, 0),
            null,
          ),
        ),
      ),
    );
  }
}
