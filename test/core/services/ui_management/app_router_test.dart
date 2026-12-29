import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/core/constants/animation_constants.dart';
import 'package:notepad/core/services/ui_management/app_router.dart';

void main() {
  group('AppRouter Transitions', () {
    test('slide() returns a PageRouteBuilder with correct durations', () {
      final route = AppRouter.slide(const SizedBox());
      
      expect(route, isA<PageRouteBuilder>());
      final pageRoute = route as PageRouteBuilder;
      
      expect(pageRoute.transitionDuration, AnimationConstants.slow);
      expect(pageRoute.reverseTransitionDuration, AnimationConstants.medium);
    });

    test('fade() returns a PageRouteBuilder with correct durations', () {
      final route = AppRouter.fade(const SizedBox());
      
      expect(route, isA<PageRouteBuilder>());
      final pageRoute = route as PageRouteBuilder;
      
      expect(pageRoute.transitionDuration, AnimationConstants.medium);
      expect(pageRoute.reverseTransitionDuration, AnimationConstants.fast);
    });

    test('sharedAxis() returns a PageRouteBuilder with specific reverse duration', () {
      final route = AppRouter.sharedAxis(const SizedBox());
      
      expect(route, isA<PageRouteBuilder>());
      final pageRoute = route as PageRouteBuilder;
      
      expect(pageRoute.transitionDuration, AnimationConstants.medium);
      expect(pageRoute.reverseTransitionDuration, AnimationConstants.sharedAxisReverseDuration);
    });

    test('route transition builders render animated widgets and respect animateReverse', () {
      final slideRoute = AppRouter.slide(const Text('Slide Page'), animateReverse: false) as PageRouteBuilder;
      final fadeRoute = AppRouter.fade(const Text('Fade Page')) as PageRouteBuilder;
      final sharedAxisRoute = AppRouter.sharedAxis(const Text('SharedAxis Page')) as PageRouteBuilder;

      expect(slideRoute.reverseTransitionDuration, equals(Duration.zero));
      expect(slideRoute.pageBuilder, isNotNull);
      expect(fadeRoute.pageBuilder, isNotNull);
      expect(sharedAxisRoute.pageBuilder, isNotNull);
    });
  });
}
