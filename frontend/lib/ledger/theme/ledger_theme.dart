import 'package:material_ui/material_ui.dart';

import '../../guildhall/theme/guild_theme.dart';

/// The Ledger keeps the Guild Hall's ink and lettering but lives in its own
/// place: the hero's cabin, all logs and candlelight. These are its woods,
/// its light, the sepia of the old photograph on the wall, and the metals
/// its honours are struck in.
abstract final class CabinColors {
  /// The logs of the wall, from the shadows to where the light falls.
  static const woodDark = Color(0xFF2B1A11);
  static const woodDeep = Color(0xFF3D2618);
  static const wood = Color(0xFF55361F);
  static const woodLight = Color(0xFF6F4A2C);
  static const woodGlow = Color(0xFF8A5E37);

  /// The gaps between logs, and the grain drawn along them.
  static const seam = Color(0xFF1C110A);
  static const grain = Color(0x59190E07);

  /// The pale wood of shelves and pegs.
  static const pine = Color(0xFFB98A57);
  static const pineDeep = Color(0xFF8C6239);

  /// Candlelight.
  static const flame = Color(0xFFFFE6A3);
  static const flameDeep = Color(0xFFF2A043);
  static const glow = Color(0xFFFFC777);
  static const wax = Color(0xFFF3E6C8);
  static const waxShade = Color(0xFFD8C39B);

  static const brass = Color(0xFFD7B064);
  static const brassLight = Color(0xFFF1D894);
  static const brassDeep = Color(0xFF8E6A2C);

  /// The old photograph: its paper, and the browns it was printed in.
  static const photoPaper = Color(0xFFEDE2C6);
  static const photoPaperDark = Color(0xFFD6C49D);
  static const sepiaLight = Color(0xFFE2CBA0);
  static const sepia = Color(0xFFA9875D);
  static const sepiaDeep = Color(0xFF4A3524);

  /// Brown ink, for what is written on the photograph.
  static const inkBrown = Color(0xFF4A3020);

  /// On the wood: lettering, and quieter words.
  static const onWood = GuildColors.cream;
  static const onWoodSoft = Color(0xFFD9C29B);
}

abstract final class LedgerColors {
  static const copper = Color(0xFFD9A06C);
  static const copperDeep = Color(0xFF9A5F33);

  static const silver = Color(0xFFE6E7F0);
  static const silverDeep = Color(0xFF9DA1C0);

  static const gold = GuildColors.goldBright;
  static const goldDeep = GuildColors.gold;

  /// The blue lines a ledger is ruled with, and its red margin.
  static const rule = Color(0x2E4F517C);
  static const margin = Color(0x66B95A54);

  /// The leather of the spine.
  static const leather = Color(0xFF6A3B24);
  static const stitch = Color(0xB3E8D2A4);
}

/// How an honour is struck: unearned, then copper, silver and gold.
enum Metal {
  none(Color(0xFF8A7058), Color(0xFF4A3424), GuildColors.chalk),
  copper(LedgerColors.copper, LedgerColors.copperDeep, GuildColors.ink),
  silver(LedgerColors.silver, LedgerColors.silverDeep, GuildColors.ink),
  gold(LedgerColors.gold, LedgerColors.goldDeep, GuildColors.ink);

  const Metal(this.light, this.dark, this.mark);
  final Color light;
  final Color dark;
  final Color mark;

  /// The metal for an honour at [tier] out of [tiers].
  static Metal forTier(int tier, int tiers) {
    if (tier <= 0) return none;
    if (tier >= tiers) return gold;
    // With three tiers: copper, silver, gold. With two: copper, gold.
    return tier == 1 ? copper : silver;
  }
}
