abstract final class GuildAssets {
  static const _dir = 'assets/images/guildhall';

  static const crestSword = '$_dir/crest_sword.png';
  static const torch = '$_dir/torch.png';
  static const daggerPin = '$_dir/dagger_pin.png';

  static const rankShield = '$_dir/rank_shield.png';
  static const coinPouch = '$_dir/coin_pouch.png';

  static const badgeFlame = '$_dir/badge_flame.png';
  static const badgeSkull = '$_dir/badge_skull.png';
  static const buddyEnvelope = '$_dir/buddy_envelope.png';
  static const buddyWizard = '$_dir/buddy_wizard.png';
  static const buddyWizardFace = '$_dir/buddy_wizard_face.png';
  static const buddyPrincess = '$_dir/buddy_princess.png';
  static const buddyPrincessFace = '$_dir/buddy_princess_face.png';
  static const iconSkull = '$_dir/icon_skull.png';
  static const iconHourglass = '$_dir/icon_hourglass.png';
  static const iconCrown = '$_dir/icon_crown.png';

  static const emblemIronBody = '$_dir/journey_iron_body.png';
  static const emblemScholarTower = '$_dir/journey_scholar_tower.png';

  static const questBoot = '$_dir/quest_boot.png';
  static const questPotion = '$_dir/quest_potion.png';
  static const questScroll = '$_dir/quest_scroll.png';
  static const questSword = '$_dir/quest_sword.png';
  static const bossDragon = '$_dir/boss_dragon.png';

  /// The picture for a quest's `icon` as the server names it. Accepts the
  /// short name (`boot`), the file name (`quest_boot.png`) or the full asset
  /// path. Unknown or missing names get a scroll, or the dragon for a boss,
  /// so a notice never shows a broken image.
  static String questIcon(String? name, {bool isBoss = false}) =>
      _questIcons[_key(name, 'quest_')] ?? (isBoss ? bossDragon : questScroll);

  /// The emblem for a journey's `emblem` as the server names it, read the
  /// same way as [questIcon]. Unknown or missing names get the rank shield.
  static String journeyEmblem(String? name) =>
      _emblems[_key(name, 'journey_')] ?? rankShield;

  static const _questIcons = {
    'boot': questBoot,
    'potion': questPotion,
    'scroll': questScroll,
    'sword': questSword,
    'dragon': bossDragon,
    'boss': bossDragon,
    'boss_dragon': bossDragon,
  };

  static const _emblems = {
    'iron_body': emblemIronBody,
    'scholar_tower': emblemScholarTower,
    'shield': rankShield,
    'rank_shield': rankShield,
    'clean_hearth': rankShield,
  };

  /// `assets/images/guildhall/quest_boot.png`, `quest_boot`, `Boot` -> `boot`
  static String _key(String? name, String prefix) {
    var key = (name ?? '').trim().toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    key = key.split('/').last;
    final dot = key.lastIndexOf('.');
    if (dot > 0) key = key.substring(0, dot);
    return key.startsWith(prefix) ? key.substring(prefix.length) : key;
  }
}
