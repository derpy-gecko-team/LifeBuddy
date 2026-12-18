import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../bazaar/data/bazaar_repository.dart';
import '../../bazaar/data/models.dart';
import '../../bazaar/state/bazaar_controller.dart';
import '../../bazaar/theme/bazaar_assets.dart';
import '../../guildhall/data/models.dart';
import '../../guildhall/theme/guild_theme.dart';
import '../../guildhall/widgets/guild_feedback.dart';
import '../../guildhall/widgets/guild_scaffold.dart';
import '../../guildhall/widgets/ornaments.dart';
import '../data/guild_card.dart';
import '../theme/ledger_theme.dart';
import '../widgets/cabin.dart';
import '../widgets/hero_photo.dart';
import '../widgets/ledger_widgets.dart';

/// Dress the hero's portrait with what they keep in their Bazaar chest: who
/// sits for it, the companion at their feet, what hangs around it, its frame
/// and the title written under it. Choosing one wears it, as in the Bazaar.
class EditCardPage extends StatelessWidget {
  const EditCardPage({super.key, required this.name, required this.bazaar, this.hero, this.onOpenBazaar});

  final String name;
  final BazaarController bazaar;
  final ValueListenable<HeroProgress?>? hero;

  /// Takes the hero to the stall for more to choose from.
  final VoidCallback? onOpenBazaar;

  /// What can be chosen, slot by slot, and what to say when there is nothing.
  static const _slots = [
    _Slot(
      CardSlot.portrait,
      'Avatar',
      'No avatar yet',
      'A figure in shadow',
      'Avatars are sold at the Bazaar, on the Avatars shelf.',
    ),
    _Slot(CardSlot.companion, 'Companion', 'On your own', null, 'Companions are found in the Bazaar’s Menagerie.'),
    _Slot(CardSlot.head, 'On the corner', 'Nothing', 'Just the nail', 'Hats and helms are sold on the Avatars shelf.'),
    _Slot(CardSlot.cape, 'On the peg', 'Nothing', 'Just the peg', 'Cloaks are sold among the Cosmetics.'),
    _Slot(CardSlot.frame, 'Frame', 'Plain print', 'Bare paper', 'Frames are sold on the Avatars shelf.'),
    _Slot(
      CardSlot.title,
      'Title',
      'No title',
      null,
      'Titles are written by the Bazaar’s scribe, for a price.',
      art: false,
    ),
  ];

  Future<void> _wear(BuildContext context, String slot, Ware? choice) async {
    final data = bazaar.data;
    if (bazaar.busy || data == null) return;
    try {
      if (choice != null) {
        await bazaar.setWorn(choice.id, true);
      } else {
        // "None": take off whatever is worn in that slot.
        for (final w in GuildCard.owned(data, slot)) {
          if (w.worn) await bazaar.setWorn(w.id, false);
        }
      }
    } on BazaarException catch (e) {
      if (context.mounted) showGuildToast(context, e.message);
    } catch (_) {
      if (context.mounted) showGuildToast(context, 'The portrait could not be changed. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return CabinScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GuildTopBar(
            back: GuildBackLink(label: 'Cabin', onTap: () => Navigator.of(context).maybePop()),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([bazaar, ?hero]),
              builder: (context, _) {
                final data = bazaar.data;
                final card = GuildCard.of(name, data);
                final enabled = data != null && !bazaar.busy;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    GuildSpace.gutter,
                    GuildSpace.sm,
                    GuildSpace.gutter,
                    GuildSpace.huge,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Your portrait', style: GuildText.title(GuildTitle.xxl, color: CabinColors.onWood)),
                    ),
                    Text(
                      'Dress it with what you keep in your Bazaar chest.',
                      style: GuildText.aside(GuildType.md, color: CabinColors.onWoodSoft),
                    ),
                    const SizedBox(height: GuildSpace.lg),
                    HeroPhoto(card: card, hero: hero?.value, maxPaperWidth: 220),
                    for (final slot in _slots) ...[
                      const SizedBox(height: GuildSpace.xl),
                      _SlotGroup(
                        slot: slot,
                        owned: GuildCard.owned(data, slot.id),
                        onWear: enabled ? (w) => _wear(context, slot.id, w) : null,
                      ),
                    ],
                    if (onOpenBazaar != null) ...[
                      const SizedBox(height: GuildSpace.xxl),
                      GuildButton(
                        label: 'Find more at the Bazaar',
                        kind: GuildButtonKind.reward,
                        onPressed: onOpenBazaar,
                      ),
                    ],
                    const SizedBox(height: GuildSpace.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(BazaarAssets.titleScroll, height: 22),
                        const SizedBox(width: GuildSpace.sm),
                        Flexible(
                          child: Text(
                            'Your name is the one you signed up with.',
                            textAlign: TextAlign.center,
                            style: GuildText.aside(GuildType.sm, color: CabinColors.onWoodSoft),
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Slot {
  const _Slot(this.id, this.caption, this.none, this.noneSubtitle, this.emptyNote, {this.art = true});

  final String id;
  final String caption;
  final String none;
  final String? noneSubtitle;

  /// Under the group when the hero owns nothing for this slot.
  final String emptyNote;

  /// Whether choices are shown with their picture.
  final bool art;
}

class _SlotGroup extends StatelessWidget {
  const _SlotGroup({required this.slot, required this.owned, required this.onWear});

  final _Slot slot;
  final List<Ware> owned;
  final ValueChanged<Ware?>? onWear;

  @override
  Widget build(BuildContext context) {
    final wearing = owned.any((w) => w.worn);
    final onWear = this.onWear;
    return PreferenceGroup(
      caption: slot.caption,
      seed: stableSeed(slot.id) % 97,
      note: owned.isEmpty ? slot.emptyNote : null,
      children: [
        PreferenceChoice(
          title: slot.none,
          subtitle: slot.noneSubtitle,
          leading: slot.art ? const _Thumb() : null,
          selected: !wearing,
          onTap: onWear == null ? null : () => onWear(null),
        ),
        for (final w in owned)
          PreferenceChoice(
            title: slot.id == CardSlot.title ? '“${GuildCard.titleOf(w)}”' : w.name,
            subtitle: w.blurb,
            leading: slot.art ? _Thumb(asset: GuildCard.art(w)) : null,
            selected: w.worn,
            onTap: onWear == null ? null : () => onWear(w),
          ),
      ],
    );
  }
}

/// A choice's picture on a little round of paper, or an empty dashed ring.
class _Thumb extends StatelessWidget {
  const _Thumb({this.asset});

  final String? asset;

  @override
  Widget build(BuildContext context) {
    const size = 46.0;
    final asset = this.asset;
    if (asset == null) {
      return const SizedBox.square(
        dimension: size,
        child: DashedBorder(color: GuildColors.pencil, circle: true, child: SizedBox.expand()),
      );
    }
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: GuildColors.parchment,
        shape: BoxShape.circle,
        border: Border.all(color: GuildColors.pencil, width: 1.4),
      ),
      child: Image.asset(asset, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
    );
  }
}
