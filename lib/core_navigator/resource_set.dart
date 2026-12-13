import 'package:collection/collection.dart';

/// 不可变的有序 [int] 集合，预计算 hashCode
/// 作为 A* 状态字段被反复哈希/比较时，比 [Set<int>] 快得多
class ResourceSet {
  final List<int> _items; // 严格升序、长度固定、外部不可改
  final int _hash;
  ResourceSet._(this._items, this._hash);

  static final ResourceSet empty = ResourceSet._(const <int>[], 0);
  factory ResourceSet.singleton(int x) {
    final items = <int>[x];
    return ResourceSet._(items, Object.hashAll(items));
  }
  factory ResourceSet.unsafeSorted(List<int> sorted) {
    assert(sorted.isSorted(Comparable.compare));
    return ResourceSet._(sorted, Object.hashAll(sorted));
  }

  /// 返回包含 [x] 的新集合；若已包含则返回 this
  ResourceSet add(int x) {
    final i = _lowerBound(x);
    if (i < _items.length && _items[i] == x) return this;
    final len = _items.length;
    final next = List<int>.filled(len + 1, 0, growable: false);
    for (int j = 0; j < i; j++) {
      next[j] = _items[j];
    }
    next[i] = x;
    for (int j = i; j < len; j++) {
      next[j + 1] = _items[j];
    }
    return ResourceSet._(next, Object.hashAll(next));
  }
  /// 返回包含原集合与 [elements] 中所有元素的新集合；
  /// 若没有新增任何元素，则返回 this。
  ResourceSet addAll(Iterable<int> elements) {
    final toAdd = elements.toSet().sorted(Comparable.compare);
    if (toAdd.isEmpty) return this;
    final n = _items.length;
    final m = toAdd.length;
    final next = <int>[];
    int i = 0, j = 0;
    while (i < n && j < m) {
      final a = _items[i];
      final b = toAdd[j];
      if (a < b) {
        next.add(a);
        i++;
      } else if (a > b) {
        next.add(b);
        j++;
      } else {
        next.add(a);
        i++;
        j++;
      }
    }
    while (i < n) {
      next.add(_items[i++]);
    }
    while (j < m) {
      next.add(toAdd[j++]);
    }
    if (next.length == n) return this;
    return ResourceSet._(next, Object.hashAll(next));
  }

  bool contains(int x) {
    final i = _lowerBound(x);
    return i < _items.length && _items[i] == x;
  }

  int get length => _items.length;

  int _lowerBound(int x) {
    int lo = 0;
    int hi = _items.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (_items[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  @override
  int get hashCode => _hash;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ResourceSet) return false;
    if (_hash != other._hash) return false;
    final a = _items;
    final b = other._items;
    final n = a.length;
    if (n != b.length) return false;
    for (int i = 0; i < n; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  String toString() => 'ResourceSet($_items)';
}
