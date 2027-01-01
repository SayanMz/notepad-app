import 'package:material_ui/material_ui.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notepad/features/note/services/voice_ai/formatting_target_resolver.dart';

QuillController _controllerFor(String text, {TextSelection? selection}) {
  return QuillController(
    document: Document()..insert(0, text),
    selection: selection ?? const TextSelection.collapsed(offset: 0),
    keepStyleOnNewLine: false,
  );
}

void main() {
  test(
    'resolve returns the current selection for selection-based commands',
    () {
      final controller = _controllerFor(
        'Hello world',
        selection: const TextSelection(baseOffset: 0, extentOffset: 5),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: 'Hello world',
        target: 'selection',
        occurrence: 'all',
        commandText: 'make it bold',
        key: 'bold',
      );

      expect(resolution.isSelectionTarget, isTrue);
      expect(resolution.hasSelection, isTrue);
      expect(resolution.ranges, [
        {'start': 0, 'len': 5},
      ]);
    },
  );

  test('resolve expands positional line targets correctly', () {
    final controller = _controllerFor('First line\nSecond line\nThird line');

    final resolution = VoiceFormattingTargetResolver.resolve(
      controller: controller,
      plainText: 'First line\nSecond line\nThird line',
      target: 'line:second',
      occurrence: 'all',
      commandText: 'center the second line',
      key: 'align',
    );

    expect(resolution.ranges, [
      {'start': 11, 'len': 12},
    ]);
  });

  test('resolve supports global commands and literal occurrence filtering', () {
    final controller = _controllerFor('alpha beta alpha beta');

    final global = VoiceFormattingTargetResolver.resolve(
      controller: controller,
      plainText: 'alpha beta alpha beta',
      target: 'everything',
      occurrence: 'all',
      commandText: 'format everything',
      key: 'bold',
    );

    expect(global.isGlobal, isTrue);
    expect(global.ranges, [
      {'start': 0, 'len': 21},
    ]);

    final literal = VoiceFormattingTargetResolver.resolve(
      controller: controller,
      plainText: 'alpha beta alpha beta',
      target: 'alpha beta',
      occurrence: 'second',
      commandText: 'make the second alpha beta bold',
      key: 'bold',
    );

    expect(literal.ranges, [
      {'start': 11, 'len': 10},
    ]);
  });

  test('resolve marks empty positional lines as skipped for inline styles', () {
    final controller = _controllerFor('');

    final resolution = VoiceFormattingTargetResolver.resolve(
      controller: controller,
      plainText: '',
      target: 'line:first',
      occurrence: 'all',
      commandText: 'make the empty line bold',
      key: 'bold',
    );

    expect(resolution.ranges, isEmpty);
    expect(resolution.skippedInlineOnEmpty, isTrue);
  });

  group('cursor-based positional targeting (no selection)', () {
    const docText = 'First para\n\nSecond para\nLine two\n\nLast para\n';

    test('resolves paragraph:this from collapsed cursor in first paragraph', () {
      final controller = _controllerFor(
        docText,
        selection: const TextSelection.collapsed(offset: 0),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'make this paragraph bold',
        key: 'bold',
      );

      expect(resolution.ranges, [
        {'start': 0, 'len': 10},
      ]);
    });

    test('resolves paragraph:this from collapsed cursor in middle paragraph', () {
      final controller = _controllerFor(
        docText,
        selection: const TextSelection.collapsed(offset: 20),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'turn this paragraph into a checklist',
        key: 'list',
      );

      expect(resolution.ranges, [
        {'start': 12, 'len': 20},
      ]);
    });

    test('resolves paragraph:this at end of document', () {
      final controller = _controllerFor(
        docText,
        selection: TextSelection.collapsed(offset: docText.length),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'center this paragraph',
        key: 'align',
      );

      expect(resolution.ranges, [
        {'start': 34, 'len': 9},
      ]);
    });

    test('resolves natural phrase "this paragraph" without selection', () {
      final controller = _controllerFor(
        docText,
        selection: const TextSelection.collapsed(offset: 15),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'this paragraph',
        occurrence: 'all',
        commandText: 'make this paragraph italic',
        key: 'italic',
      );

      expect(resolution.ranges, [
        {'start': 12, 'len': 20},
      ]);
    });

    test('keeps active selection priority over cursor paragraph', () {
      final controller = _controllerFor(
        docText,
        selection: const TextSelection(baseOffset: 12, extentOffset: 18),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'make this paragraph bold',
        key: 'bold',
      );

      expect(resolution.hasSelection, isTrue);
      expect(resolution.ranges, [
        {'start': 12, 'len': 6},
      ]);
    });

    test('trims leading newline when extra blank lines precede paragraph', () {
      const spacedText = 'Para one\n\n\nPara two\n';
      final controller = _controllerFor(
        spacedText,
        selection: const TextSelection.collapsed(offset: 13),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: spacedText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'make this paragraph bold',
        key: 'bold',
      );

      expect(resolution.ranges, [
        {'start': 11, 'len': 8},
      ]);
    });

    test('resolves line:this and keeps cursor before newline after period', () {
      const sentenceText = 'First line.\nSecond line.\n';
      final controller = _controllerFor(
        sentenceText,
        selection: const TextSelection.collapsed(offset: 11),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: sentenceText,
        target: 'line:this',
        occurrence: 'all',
        commandText: 'underline this line',
        key: 'underline',
      );

      expect(resolution.ranges, [
        {'start': 0, 'len': 11},
      ]);
    });

    test('returns empty ranges when selection is invalid', () {
      final controller = _controllerFor(
        docText,
        selection: const TextSelection.collapsed(offset: -1),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: docText,
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'make this paragraph bold',
        key: 'bold',
      );

      expect(resolution.ranges, isEmpty);
    });

    test('skips inline formatting on empty document with cursor at 0', () {
      final controller = _controllerFor(
        '\n',
        selection: const TextSelection.collapsed(offset: 0),
      );

      final resolution = VoiceFormattingTargetResolver.resolve(
        controller: controller,
        plainText: '\n',
        target: 'paragraph:this',
        occurrence: 'all',
        commandText: 'make this paragraph bold',
        key: 'bold',
      );

      expect(resolution.ranges, isEmpty);
      expect(resolution.skippedInlineOnEmpty, isTrue);
    });
  });
}
