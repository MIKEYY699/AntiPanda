/// Keeps the server's list of phones right: this phone gets alerts for whoever
/// is signed in, and none after signing out.
class PhoneRegistration {
  PhoneRegistration({
    required this.userId,
    required this.getToken,
    required this.deleteToken,
    required this.sendToken,
  });

  final String? Function() userId;
  final Future<String?> Function() getToken;
  final Future<void> Function() deleteToken;
  final Future<void> Function(String token) sendToken;

  (String, String)? _saved; // user and token the server already has
  Future<void> _last = Future.value();

  Future<void> save() => _next(() async {
    final user = userId();
    if (user == null) return;
    final token = await getToken();
    if (token == null || _saved == (user, token)) return;
    await sendToken(token);
    _saved = (user, token);
  });

  /// The old token stops working, so alerts for the last person stop too.
  Future<void> forget() => _next(() async {
    _saved = null;
    await deleteToken();
  });

  /// One at a time, so a quick sign-in cannot get the token being deleted.
  Future<void> _next(Future<void> Function() step) => _last = _last
      .then((_) => step().timeout(const Duration(seconds: 30)))
      .catchError((Object _) {}); // tried again at the next chance
}
