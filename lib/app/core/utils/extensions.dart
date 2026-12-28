extension IterableX<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    return iterator.moveNext() ? iterator.current : null;
  }

  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }

  int countWhere(bool Function(T element) test) {
    var count = 0;
    for (final element in this) {
      if (test(element)) count++;
    }
    return count;
  }
}

extension StringX on String {
  bool get isBlank => trim().isEmpty;

  String get capitalized {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }

  bool containsQuery(String query) {
    if (query.trim().isEmpty) return true;
    return toLowerCase().contains(query.trim().toLowerCase());
  }
}
