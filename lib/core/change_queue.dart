/// Runs changes one after another, for changes that have several steps.
class ChangeQueue {
  Future<void> _last = Future.value();
  bool _changing = false;

  /// Whether a change is being carried out now.
  bool get isChanging => _changing;

  /// Completes when [change] is done, with its error if it fails.
  Future<void> add(Future<void> Function() change) {
    final result = _last.then((_) async {
      _changing = true;
      try {
        await change();
      } finally {
        _changing = false;
      }
    });
    // A failed change must not block the next ones.
    _last = result.catchError((_) {});
    return result;
  }
}
