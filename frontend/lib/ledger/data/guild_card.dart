import '../../bazaar/data/models.dart';

/// The Bazaar's slots that dress the hero's portrait.
abstract final class CardSlot {
  static const portrait = 'hero';
  static const companion = 'creature';
  static const head = 'head';
  static const cape = 'cape';
  static const frame = 'frame';
  static const title = 'title';
}

/// The hero as the guild knows them: their name, the avatar in their
/// portrait, the companion beside them, and whatever they wear from the
/// Bazaar.
class GuildCard {
  const GuildCard({required this.name, this.portrait, this.companion, this.head, this.cape, this.title, this.frame});

  factory GuildCard.of(String name, BazaarData? bazaar) {
    Ware? worn(String slot) {
      for (final w in bazaar?.wares ?? const <Ware>[]) {
        if (w.owned && w.worn && w.slot == slot) return w;
      }
      return null;
    }

    return GuildCard(
      name: name,
      portrait: worn(CardSlot.portrait),
      companion: worn(CardSlot.companion),
      head: worn(CardSlot.head),
      cape: worn(CardSlot.cape),
      title: worn(CardSlot.title),
      frame: worn(CardSlot.frame),
    );
  }

  /// Who the card belongs to when nobody is logged in (developer shortcuts).
  static const stranger = 'Wanderer';

  final String name;
  final Ware? portrait;
  final Ware? companion;
  final Ware? head;
  final Ware? cape;
  final Ware? title;
  final Ware? frame;

  bool get framed => frame != null;

  /// "Ironclad" for the ware “Title: “Ironclad””.
  String? get titleText => title == null ? null : titleOf(title!);

  /// The art for a worn ware, in the dye it was bought in.
  static String art(Ware ware) => ware.artFor(ware.dye);

  /// The portrait, read aloud: who is in it, and what hangs around it.
  String describe() {
    final with_ = [if (portrait != null) 'as ${portrait!.name}', if (companion != null) 'with ${companion!.name}'];
    final around = [?head?.name, ?cape?.name];
    return [
      'Portrait of $name${with_.isEmpty ? '' : ' ${with_.join(' ')}'}',
      if (around.isNotEmpty) '${around.join(' and ')} hung beside it',
      if (frame != null) 'in the ${frame!.name}',
    ].join(', ');
  }

  static String titleOf(Ware ware) {
    final quoted = RegExp(r'[“"](.+?)[”"]').firstMatch(ware.name);
    if (quoted != null) return quoted.group(1)!;
    return ware.name.replaceFirst(RegExp(r'^Title:\s*'), '');
  }

  /// The wares the hero owns for [slot], to choose from.
  static List<Ware> owned(BazaarData? bazaar, String slot) => [
    for (final w in bazaar?.wares ?? const <Ware>[])
      if (w.owned && w.slot == slot) w,
  ];
}
