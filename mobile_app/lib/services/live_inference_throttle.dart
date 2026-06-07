class LiveInferenceThrottle {
  LiveInferenceThrottle({required this.minInterval});

  final Duration minInterval;
  DateTime? _lastStartedAt;
  bool _busy = false;

  bool tryStart({DateTime? at}) {
    if (_busy) {
      return false;
    }

    final now = at ?? DateTime.now();
    final lastStartedAt = _lastStartedAt;
    if (lastStartedAt != null && now.difference(lastStartedAt) < minInterval) {
      return false;
    }

    _busy = true;
    _lastStartedAt = now;
    return true;
  }

  void markComplete() {
    _busy = false;
  }
}
