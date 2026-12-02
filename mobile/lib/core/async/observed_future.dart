import 'dart:async';

extension ObservedFuture<T> on Future<T> {
  /// Marks this future's error as handled, so a screen that starts it but does
  /// not build its `FutureBuilder` (a list scrolled away, or an error state
  /// that replaced the list) cannot leave an uncaught failure behind.
  ///
  /// A `FutureBuilder` that does attach still receives the same value or error
  /// and shows it exactly as before.
  Future<T> observed() {
    ignore();
    return this;
  }
}
