import 'dart:async';

/// Chhota in-memory TTL cache — admin panel ki lists (products / orders /
/// reviews) ke liye.
///
/// MASLA (Dec 2026): panel ki har list har dafa Appwrite se dobara
/// download hoti thi — products (~1,978 docs) to `limit 100` wali loop
/// se ~20 sequential requests mein aate hain. Refresh button, order
/// status change (`_syncProductsStock` → poora `loadProducts()`), aur
/// Reviews kholna (`fetchAllProducts()` sirf product naam ke liye) —
/// har aik poora catalogue dobara mangta tha. Is liye Products /
/// Orders / Dashboard par aana-jaana slow tha.
///
/// HAL: aik dafa load ho to list 3 minute tak cache mein rehti hai.
/// Wapas aane par cached data foran dikhta hai (koi network, koi
/// spinner nahi); cache purana ho to purani list dikha kar background
/// mein taza hota hai (stale-while-revalidate). Refresh button hamesha
/// zabardasti taza karta hai. Mutation (save/delete/status change) ke
/// baad local list hi cache ban jati hai — purana data kabhi nahi
/// dikhta. Write hamesha foran server par jati hai; cache sirf READ
/// par hai. Koi naya backend / paid service nahi — sirf Dart memory.
class AdminCache<T> {
  AdminCache({this.ttl = const Duration(minutes: 3)});

  /// Cache kitni der fresh mana jaye. Default 3 minute — admin panel
  /// mein naya order/product aane par Refresh dabane ya 3 minute
  /// baad khud taza ho jata hai.
  final Duration ttl;

  List<T>? _data;
  DateTime? _fetchedAt;
  Future<List<T>>? _inFlight;

  /// Cache ki generation — [invalidate] par badh jati hai.
  /// Logout/login ke darmiyan purani session ki chalti hui
  /// fetch mukammal ho bhi jaye to us ka result nayi
  /// session ke cache mein nahi ghus sakta.
  int _generation = 0;
  int? _inFlightGeneration;

  bool get hasData => _data != null;

  bool get isFresh =>
      _data != null &&
      _fetchedAt != null &&
      DateTime.now().difference(_fetchedAt!) < ttl;

  /// Cache mein maujood list (fresh ho ya stale) — foran dikhane
  /// ke liye. Khaali ho to null.
  List<T>? get data => _data;

  /// Cached list fresh ho to foran wapas (koi network nahi).
  /// Warna [fetch] chalao — aur agar aik fetch pehle se chal raha
  /// ho to dobara request NAHI bhejo, usi ka result do (in-flight
  /// dedup: refresh do dafa dabane ya do views ke aik saath load
  /// karne par bhi aik hi download).
  Future<List<T>> getOrFetch({
    required Future<List<T>> Function() fetch,
    bool forceRefresh = false,
  }) {
    if (!forceRefresh && isFresh) return Future.value(_data!);
    final generation = _generation;
    final inFlight = _inFlight;
    if (inFlight != null && _inFlightGeneration == generation) {
      return inFlight;
    }

    late final Future<List<T>> future;
    future = fetch().then((fresh) {
      // Fetch ke darmiyan logout/login par cache invalidate
      // ho gaya ho to purani session ka result cache mein
      // mat rakho — caller ko result mil sakta hai, lekin
      // controller bhi session generation check kar ke use
      // list mein nahi lagata.
      if (_generation == generation) {
        _data = fresh;
        _fetchedAt = DateTime.now();
      }
      if (identical(_inFlight, future)) {
        _inFlight = null;
        _inFlightGeneration = null;
      }
      return fresh;
    }, onError: (Object e) {
      if (identical(_inFlight, future)) {
        _inFlight = null;
        _inFlightGeneration = null;
      }
      throw e;
    });
    _inFlight = future;
    _inFlightGeneration = generation;
    return future;
  }

  /// Mutation (save/delete/status change) ke baad: local list hi
  /// cache hai — use save kar ke waqt naya kar do, taaki agla load
  /// dobara download na kare. List ki copy rakhi jati hai taaki
  /// baad ki tabdeeli cache ko chupke se na badle.
  void markFresh(List<T> data) {
    _data = List<T>.of(data);
    _fetchedAt = DateTime.now();
  }

  /// Cache bilkul saaf karo. Chalti hui fetch ka result bhi
  /// ab cache mein nahi aaye ga aur agli fetch us purani
  /// in-flight request ko reuse nahi kare gi.
  void invalidate() {
    _generation++;
    _data = null;
    _fetchedAt = null;
    _inFlight = null;
    _inFlightGeneration = null;
  }
}
