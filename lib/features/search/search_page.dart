import 'package:material_ui/material_ui.dart';
import 'package:notepad/core/constants/animation_constants.dart';
import 'package:notepad/core/extensions/context_extensions.dart';
import 'package:notepad/features/note/note_constants.dart';
import 'package:notepad/features/search/controllers/search_controller.dart'
    as search_ctrl;
import 'package:notepad/features/search/widgets/smooth_slide_fade.dart';
import 'package:notepad/features/search/widgets/header/search_collapsible_header.dart';
import 'package:notepad/features/search/widgets/results/results_view.dart';

// Strict heights to guarantee pixel-perfect padding
// 56 (AppBar) + 12 (Gap) + 124 (2 Chip Rows + Section Header + Padding)
const double kSearchTopBarHeight = 192.0;
const double kSearchMetadataHeight = 56.0;

// Search page coordinates query input, filters, results, and scroll-driven header visibility.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final search_ctrl.SearchController _searchController =
      search_ctrl.SearchController();
  final FocusNode _searchFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (context.viewInsetsBottom > 0) {
          FocusManager.instance.primaryFocus?.unfocus();
          Future.delayed(
            NoteConstants.notePageKeyboardDismissDelay,
            () {
              if (context.mounted) Navigator.of(context).pop();
            },
          );
        } else {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              _searchController.handleScrollNotification(notification);
              return false;
            },
            child: Stack(
              children: [
                Positioned.fill(
                  //Initial + Empty State + Drag Handle + Search Result cards
                  child: ResultsView(
                    controller: _searchController,
                    scrollController: _scrollController,
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      //BLOCK A: Dynamically hide the AppBar + Quick Chips
                      ValueListenableBuilder<bool>(
                        valueListenable: _searchController.showTopBars,
                        builder: (context, showTop, _) {
                          return Material(
                            color: context.theme.scaffoldBackgroundColor,
                            elevation: 0,
                            child: SmoothSlideFade(
                              showTopBars: showTop,
                              child: SearchCollapsibleHeader(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                              ),
                            ),
                          );
                        },
                      ),

                      // BLOCK B: Pinned Results Count
                      Material(
                        color: context.theme.scaffoldBackgroundColor,
                        elevation: 0,
                        child: ResultsMetadataHeader(
                          controller: _searchController,
                          onClearFilter: () {
                            _searchController.showHeaders();
                            if (_scrollController.hasClients) {
                              _scrollController.animateTo(
                                0.0,
                                duration: AnimationConstants.fast,
                                curve: Curves.easeOut,
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
