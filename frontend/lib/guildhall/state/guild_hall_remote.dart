import 'package:flutter/foundation.dart';

/// A way for the rest of the app to reach into the Guild Hall: to say the
/// quests have changed behind its back, or to ask it to show a quest or a
/// journey.
///
/// The Buddy uses it: when a conversation posts or fulfils a quest, the
/// board is told to look again, and a tap on the quest in the Buddy's answer
/// opens that quest's notice. The map uses it to open a tile's journey.
class GuildHallRemote extends ChangeNotifier {
  String? _questToOpen;
  String? _journeyToOpen;

  /// The quests changed somewhere else; fetch them again.
  void refresh() => notifyListeners();

  /// Fetch the quests again, then open this one.
  void openQuest(String questId) {
    _questToOpen = questId;
    notifyListeners();
  }

  /// Fetch the quests again, then open this journey's page.
  void openJourney(String journeyId) {
    _journeyToOpen = journeyId;
    notifyListeners();
  }

  /// The quest asked for since the last call, if any. Asking clears it.
  String? takeQuestToOpen() {
    final id = _questToOpen;
    _questToOpen = null;
    return id;
  }

  /// The journey asked for since the last call, if any. Asking clears it.
  String? takeJourneyToOpen() {
    final id = _journeyToOpen;
    _journeyToOpen = null;
    return id;
  }
}
