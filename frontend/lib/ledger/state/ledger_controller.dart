import 'package:flutter/foundation.dart';

import '../../guildhall/data/models.dart';
import '../../guildhall/data/quest_repository.dart';

/// Reads the hero's standing from the Guild Hall for the Ledger. The Ledger
/// keeps its own copy, so reading it never disturbs the board.
class LedgerController extends ChangeNotifier {
  LedgerController(this._quests, {Future<void> Function()? beforeFirstLoad}) : _beforeFirstLoad = beforeFirstLoad;

  final QuestRepository _quests;
  Future<void> Function()? _beforeFirstLoad;

  GuildHallData? _hall;

  /// The last standing read. Kept while a newer one is being read, and when
  /// reading it again fails, so the page never blanks.
  GuildHallData? get hall => _hall;

  Object? _error;
  Object? get error => _error;

  bool _loading = false;
  bool get loading => _loading;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final warmUp = _beforeFirstLoad?.call();
      _beforeFirstLoad = null;
      final hall = await _quests.fetchGuildHall();
      await warmUp;
      _hall = hall;
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
