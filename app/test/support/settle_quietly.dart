Future<void> settleQuietly(Future<Object?> future) =>
    future.asStream().handleError((Object _) {}).drain<void>();
