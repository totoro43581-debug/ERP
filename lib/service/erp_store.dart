import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart'
    show Supabase, AuthChangeEvent;

typedef ErpData = Map<String, dynamic>;

class Timestamp {
  final DateTime value;
  const Timestamp.fromDate(this.value);
  DateTime toDate() => value;
  ErpData toJson() => {'_hoho_date': value.toUtc().toIso8601String()};
}

dynamic decodeValue(dynamic value) {
  if (value is List) return value.map(decodeValue).toList();
  if (value is ErpData) {
    if (value.length == 1 && value['_hoho_date'] is String) {
      return Timestamp.fromDate(DateTime.parse(value['_hoho_date']).toLocal());
    }
    return value.map((k, v) => MapEntry(k, decodeValue(v)));
  }
  return value;
}

class ErpStore {
  ErpStore._();
  static final instance = ErpStore._();
  static const serverTime = {'_hoho_server': true};
  final changes = StreamController<String>.broadcast();
  ErpQuery collection(String kind) => ErpQuery(kind);
  WriteBatch batch() => WriteBatch();
  void listen() {
    Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (event.event == AuthChangeEvent.signedOut) changes.add('*');
    }, onError: (Object _) => changes.add('*'));
  }

  Future<List<String>> commit(List<ErpData> actions) async {
    final result = await Supabase.instance.client.rpc('hoho_write',
        params: {'actions': jsonDecode(jsonEncode(actions))});
    for (final kind in actions.map((a) => a['kind'] as String).toSet()) {
      changes.add(kind);
    }
    return List<String>.from(result);
  }

  // Refresh immediately after a local write and periodically for other PCs.
  Stream<T> watch<T>(String kind, Future<T> Function() load) {
    late StreamController<T> output;
    StreamSubscription<String>? sub;
    Timer? timer;
    bool busy = false, again = false, stopped = false;
    Future<void> refresh() async {
      if (stopped) return;
      if (busy) {
        again = true;
        return;
      }
      busy = true;
      try {
        final data = await load();
        if (!stopped) output.add(data);
      } catch (e, s) {
        if (!stopped) output.addError(e, s);
      } finally {
        busy = false;
        if (again) {
          again = false;
          refresh();
        }
      }
    }

    output = StreamController<T>(onListen: () {
      sub = changes.stream.where((v) => v == kind || v == '*').listen((_) {
        refresh();
      });
      timer = Timer.periodic(const Duration(seconds: 30), (_) {
        refresh();
      });
      refresh();
    }, onCancel: () {
      stopped = true;
      timer?.cancel();
      sub?.cancel();
    });
    return output.stream;
  }
}

class DocumentSnapshot<T> {
  DocumentSnapshot(this.reference, this._data);
  final DocumentReference<T> reference;
  final T? _data;
  String get id => reference.id;
  bool get exists => _data != null;
  T? data() => _data;
}

class RecordSnapshot<T> extends DocumentSnapshot<T> {
  RecordSnapshot(super.reference, super.data);
  @override
  T data() => super.data()!;
}

class QuerySnapshot<T> {
  QuerySnapshot(this.docs);
  final List<RecordSnapshot<T>> docs;
}

class ErpQuery {
  ErpQuery(this.kind, {this.parent});
  final String kind;
  final String? parent;
  int? maximum;
  String? sort;
  bool? deleted;
  String? start, end;
  ErpQuery limit(int n) {
    maximum = n;
    return this;
  }

  ErpQuery orderBy(String key, {required bool descending}) {
    if (!descending || !['createdAt', 'deletedAt'].contains(key)) {
      throw ArgumentError(key);
    }
    sort = key;
    return this;
  }

  ErpQuery where(String key,
      {bool? isEqualTo,
      Timestamp? isGreaterThanOrEqualTo,
      Timestamp? isLessThanOrEqualTo}) {
    if (key == 'isDeleted') {
      deleted = isEqualTo;
    } else if (key == 'date') {
      start = isGreaterThanOrEqualTo?.value.toUtc().toIso8601String() ?? start;
      end = isLessThanOrEqualTo?.value.toUtc().toIso8601String() ?? end;
    } else {
      throw ArgumentError(key);
    }
    return this;
  }

  DocumentReference<ErpData> doc(String id) => DocumentReference(this, id);
  Future<DocumentReference<ErpData>> add(ErpData data) async {
    final ids = await ErpStore.instance.commit([
      {'kind': kind, 'parent': parent, 'op': 'add', 'data': data}
    ]);
    return doc(ids.single);
  }

  Future<QuerySnapshot<ErpData>> get({String? id}) async {
    final rows = <RecordSnapshot<ErpData>>[];
    while (true) {
      final left = (maximum ?? (rows.length + 500)) - rows.length;
      if (left <= 0) break;
      final take = left > 500 ? 500 : left;
      final List page =
          await Supabase.instance.client.rpc('hoho_read', params: {
        'kind': kind,
        'parent': parent,
        'item': id,
        'after_date': start,
        'before_date': end,
        'deleted': deleted,
        'sorting': sort,
        'skip_rows': rows.length,
        'take_rows': take
      });
      for (final r in page) {
        rows.add(
            RecordSnapshot<ErpData>(doc(r['id']), decodeValue(r['payload'])));
      }
      if (page.length < take || id != null) break;
    }
    return QuerySnapshot(rows);
  }

  Stream<QuerySnapshot<ErpData>> snapshots(
          {bool includeMetadataChanges = false}) =>
      ErpStore.instance.watch(kind, () => get());
}

class DocumentReference<T> {
  DocumentReference(this.query, this.id);
  final ErpQuery query;
  final String id;
  ErpQuery collection(String child) => ErpQuery(child, parent: id);
  Future<DocumentSnapshot<T>> get() async {
    final list = (await query.get(id: id)).docs;
    return DocumentSnapshot<T>(
        this, list.isEmpty ? null : list.single.data() as T);
  }

  Stream<DocumentSnapshot<T>> snapshots() =>
      ErpStore.instance.watch(query.kind, get);
  ErpData action(String op, ErpData data) => {
        'kind': query.kind,
        'parent': query.parent,
        'id': id,
        'op': op,
        'data': data
      };
  Future<void> update(ErpData data) async {
    await ErpStore.instance.commit([action('update', data)]);
  }

  Future<void> set(ErpData data, SetOptions options) async {
    await ErpStore.instance.commit([action('merge', data)]);
  }

  Future<void> delete() async {
    await ErpStore.instance.commit([action('delete', {})]);
  }
}

class SetOptions {
  SetOptions({required this.merge});
  final bool merge;
}

class WriteBatch {
  final actions = <ErpData>[];
  void set(DocumentReference ref, ErpData data, SetOptions options) =>
      actions.add(ref.action('merge', data));
  void update(DocumentReference ref, ErpData data) =>
      actions.add(ref.action('update', data));
  Future<void> commit() async {
    if (actions.isNotEmpty) await ErpStore.instance.commit(actions);
  }
}
