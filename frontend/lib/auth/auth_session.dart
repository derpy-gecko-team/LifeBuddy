import 'dart:convert';

class AuthSession {
  const AuthSession({
    required this.token,
    required this.userId,
    required this.username,
  });

  final String token;
  final int userId;
  final String username;

  /// Throws if a field is missing or has the wrong type (caller handles it).
  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        token: json['token'] as String,
        userId: (json['userId'] as num).toInt(),
        username: json['username'] as String,
      );

  Map<String, dynamic> toJson() => {
        'token': token,
        'userId': userId,
        'username': username,
      };

  /// When the JWT says it expires, or null if it can't be read.
  DateTime? get expiresAt {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final exp = (jsonDecode(payload) as Map<String, dynamic>)['exp'];
      if (exp is! num) return null;
      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
    } catch (_) {
      return null;
    }
  }

  /// True if the token is known to be expired (30 s of margin for clock
  /// drift). Unknown expiry counts as NOT expired: the server decides then.
  bool get isExpired {
    final expiry = expiresAt;
    if (expiry == null) return false;
    return DateTime.now().toUtc().isAfter(
          expiry.subtract(const Duration(seconds: 30)),
        );
  }
}