import 'package:flutter_test/flutter_test.dart';
import 'package:unicode_master_library/core/text_design/name_blueprint.dart';
import 'package:unicode_master_library/core/text_design/pro_name_engine.dart';

void main() {
  test('Pro Bio uses diverse original styles and supports custom floating tag', () {
    final batch = ProNameEngine.generateProBio(
      'NK Ritesh',
      count: 20,
      seed: 42,
      floatingTag: 'king',
    );
    expect(batch.designs.length, 20);
    final texts = batch.designs.map((d) => d.text).toSet();
    expect(texts.length, 20);
    // Floating tag renders in superscript letters inside line-art designs.
    expect(batch.designs.any((d) => d.text.contains('ᵏ')), isTrue);
    // New seamless rail & arrow-pierced archetypes are produced.
    expect(batch.designs.any((d) => d.text.contains('\u0305\u0332')), isTrue);
    expect(batch.designs.any((d) => d.text.contains('⎯')), isTrue);
    // Must NOT stamp the owner's old example prefix/suffix on every output.
    expect(batch.designs.every((d) => d.text.contains('🌾')), isFalse);
  });

  test('Free Fire stays within 12 UTF-16 slots and avoids normal spaces', () {
    final batch = ProNameEngine.generateFreeFire(
      'NK Op',
      count: 20,
      seed: 7,
      useInvisibleSpace: true,
    );
    expect(batch.designs.length, 20);
    final texts = batch.designs.map((d) => d.text).toSet();
    expect(texts.length, 20);
    for (final d in batch.designs) {
      expect(
        freeFireSlotCount(d.text),
        lessThanOrEqualTo(freeFireMaxSlots),
        reason: 'Exceeded 12 slots: ${d.text}',
      );
      expect(d.text.contains(' '), isFalse, reason: 'Normal space in ${d.text}');
    }
  });

  test('Free Fire warns honestly when input exceeds 12 slots', () {
    final batch = ProNameEngine.generateFreeFire(
      'SuperLongPlayerName',
      count: 5,
      seed: 3,
    );
    expect(batch.notes.any((n) => n.contains('12 slots')), isTrue);
  });

  test('same seed is deterministic for Pro Bio and Free Fire', () {
    final a = ProNameEngine.generateProBio('Ritesh', count: 5, seed: 99);
    final b = ProNameEngine.generateProBio('Ritesh', count: 5, seed: 99);
    expect(
      a.designs.map((d) => d.text).toList(),
      b.designs.map((d) => d.text).toList(),
    );
    final c = ProNameEngine.generateFreeFire('Ritesh', count: 5, seed: 99);
    final d = ProNameEngine.generateFreeFire('Ritesh', count: 5, seed: 99);
    expect(
      c.designs.map((d) => d.text).toList(),
      d.designs.map((d) => d.text).toList(),
    );
  });

  test('every Free Fire style respects 12-slot cap for short names', () {
    for (final style in FreeFireStyle.values) {
      final batch = ProNameEngine.generateFreeFire(
        'NK',
        count: 15,
        seed: 12,
        style: style,
      );
      expect(batch.designs.length, 15, reason: style.name);
      for (final d in batch.designs) {
        expect(
          freeFireSlotCount(d.text),
          lessThanOrEqualTo(freeFireMaxSlots),
          reason: '${style.name}: ${d.text}',
        );
      }
    }
  });

  test('extended Free Fire mode unlocks full clan & exotic templates without ASCII spaces', () {
    final batch = ProNameEngine.generateFreeFire(
      'King',
      count: 40,
      seed: 17,
      strictLimit: false,
      style: FreeFireStyle.all,
    );
    expect(batch.designs.length, 40);
    for (final d in batch.designs) {
      expect(d.text.contains(' '), isFalse, reason: 'Normal space in ${d.text}');
    }
    // Check rich styles & invisible space actually appear.
    expect(
      batch.designs.any((d) => d.text.contains(freeFireInvisibleSpace)),
      isTrue,
    );
    expect(
      batch.designs.any((d) => d.text.contains('꧁') || d.text.contains('『')),
      isTrue,
    );
  });

  test('Free Fire Cherokee, Exotic, Super & Spaced letter styles work cleanly', () {
    for (final ls in FreeFireLetterStyle.values) {
      final batch = ProNameEngine.generateFreeFire(
        'Titan',
        count: 6,
        seed: 5,
        strictLimit: ls != FreeFireLetterStyle.mono && ls != FreeFireLetterStyle.strike,
        letterStyle: ls,
      );
      expect(batch.designs, isNotEmpty, reason: ls.name);
      for (final d in batch.designs) {
        expect(d.text.contains(' '), isFalse, reason: '${ls.name}: ${d.text}');
      }
    }
  });

  test('signature presets match handcrafted Ribbon Butterfly, Arrow & Halo styles', () {
    final ribbon = NameBlueprintEngine.composeSignature(
      'Sefali',
      BlueprintPreset.ribbonButterfly,
    );
    expect(ribbon, '⸨᛫──\u0362\u20DC\u20DC⎼⎼⎼\u20E1\u20DD\uABED🎀\uABED𝑺𝒆𝒇𝒂𝒍𝒊꧊‹🦋⸩');

    final arrow = NameBlueprintEngine.composeSignature(
      'Ritesh',
      BlueprintPreset.signatureArrow,
    );
    expect(
      arrow,
      startsWith('⦁⎯\uABED\u0353\u20EE\u20EE\u20E9🌱\uABED⏤∴\uABED\u20DD🖤\uABED'),
    );
    expect(arrow, endsWith('\uABED\u0353\u20E9⍣࿎🚬⎯\u20EA⦁'));
    expect(arrow, contains('ĭ\u033D\uABED'));

    final halo = NameBlueprintEngine.composeSignature(
      'Mihir',
      BlueprintPreset.wingedHalo,
    );
    expect(halo, startsWith('⦁⎯\uABED\u0353\u20EE🪽\uABED⏤∴\uABED\u20DD'));
    expect(halo, endsWith('\uABED\u20E9⍣💜⎯⦁'));

    final batch = ProNameEngine.generateProBio('Sefali', count: 20, seed: 7);
    expect(batch.designs.first.text, ribbon);
    expect(batch.designs.length, 20);
    expect(batch.designs.map((d) => d.text).toSet().length, 20);
  });

  test('Pro Bio designs stay vibe-matched and clean without random emoji clashes', () {
    final batch = ProNameEngine.generateProBio('Ritesh', count: 40, seed: 21);
    expect(batch.designs.length, 40);
    for (final d in batch.designs) {
      // Never mix soft ribbon/cute emojis with dark smoking symbol in one name.
      final hasCute = d.text.contains('🎀') || d.text.contains('🍓');
      final hasDark = d.text.contains('🚬') || d.text.contains('🕸');
      expect(hasCute && hasDark, isFalse, reason: 'Clashing vibe in ${d.text}');
      // Never emit skull inside clean signature-inspired Pro Bio batches.
      expect(d.text.contains('💀'), isFalse, reason: 'Off-vibe emoji in ${d.text}');
    }
    // Check clean rail/bracket variety is actively produced.
    expect(
      batch.designs.any((d) => d.text.contains('⸨') || d.text.contains('⦅') || d.text.contains('〖')),
      isTrue,
    );
  });
}
