import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/text_design/name_blueprint.dart';

void main() {
  test('all 7 blueprint presets produce unique, deterministic designs', () {
    for (final preset in BlueprintPreset.values) {
      final a = NameBlueprintEngine.generateBatch(
        'NK Ritesh',
        count: 10,
        seed: 21,
        onlyPreset: preset,
        floatingTag: 'king',
      );
      final b = NameBlueprintEngine.generateBatch(
        'NK Ritesh',
        count: 10,
        seed: 21,
        onlyPreset: preset,
        floatingTag: 'king',
      );
      expect(a.designs.length, 10, reason: preset.name);
      expect(
        a.designs.map((d) => d.text).toSet().length,
        10,
        reason: 'duplicate in ${preset.name}',
      );
      expect(
        a.designs.map((d) => d.text).toList(),
        b.designs.map((d) => d.text).toList(),
        reason: 'non-deterministic ${preset.name}',
      );
    }
  });

  test('preserves Hindi letters and emoji sequences untouched', () {
    const hindi = 'रितेश';
    final batch = NameBlueprintEngine.generateBatch(hindi, count: 5, seed: 3);
    for (final d in batch.designs) {
      expect(d.text.contains('र'), isTrue);
      expect(d.text.contains('श'), isTrue);
    }
  });

  test('StyledLetter renders box, display, underline and mark in order', () {
    const letter = StyledLetter(
      original: 'R',
      display: '\u{1D411}',
      underline: '\uABED',
      mark: '\u20EA',
      boxLeft: '〖',
      boxRight: '〗',
    );
    expect(letter.render(), '〖\u{1D411}\uABED\u20EA〗');
  });

  test('BlueprintPools.twinsFor includes original and multiple twins', () {
    final twins = BlueprintPools.twinsFor('S');
    expect(twins.first, 'S');
    expect(twins.length, greaterThan(15));
  });

  test('tutorial banner helpers produce stacked mini-letters and dashed tags', () {
    expect(
      BlueprintPools.toDashedFloatingTag('cute'),
      '─\u0368─\u0367─\u036D─\u0364─',
    );
    final stacked = BlueprintPools.stackAbove('MERI', 'meri');
    expect(stacked, contains('\u036B'));
    expect(stacked, contains('\u0364'));
    expect(stacked, contains('\u036C'));
    expect(stacked, contains('\u0365'));
    expect(stacked, endsWith('\u20EF'));

    final star = NameBlueprintEngine.composeTutorialBanner(
      'Ritesh',
      BlueprintPreset.starBoxedRail,
    );
    expect(star, startsWith('★──\u20DB'));
    expect(star, contains('\u20DE\u20EA\u20DD'));

    final dash = NameBlueprintEngine.composeTutorialBanner(
      'RAVI',
      BlueprintPreset.floatingDashTag,
    );
    expect(dash, contains('─\u0368─\u0367─\u036D─\u0364─'));
    expect(dash, contains('◯‼️'));

    final quoted = NameBlueprintEngine.composeTutorialBanner(
      'PAGLU',
      BlueprintPreset.quotedArrowJet,
    );
    expect(quoted, startsWith('★⎯\u033D\u0353→"'));
    expect(quoted, endsWith('←•\u20EF'));

    final top = NameBlueprintEngine.composeTutorialBanner(
      'MERI JANNAT',
      BlueprintPreset.stackedTopBanner,
    );
    expect(top, contains('《'));
    expect(top, contains('❥'));
    expect(top, contains('》'));
  });
}
