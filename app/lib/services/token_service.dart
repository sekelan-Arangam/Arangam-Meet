import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/room_type.dart';

class TokenResponse {
  final String token;
  final String url;
  final String roomCode;
  final RoomType roomType;
  final String role;
  final bool onStage;

  const TokenResponse({
    required this.token,
    required this.url,
    required this.roomCode,
    required this.roomType,
    required this.role,
    required this.onStage,
  });
}

class TokenServiceException implements Exception {
  final String message;
  const TokenServiceException(this.message);

  @override
  String toString() => message;
}

/// Communicates with the Arangam Node.js/Express (or Cloudflare Worker) token server.
/// Never stores or sends LiveKit API keys/secrets from the client.
class TokenService {
  final String baseUrl;

  TokenService(String rawBaseUrl)
      : baseUrl = rawBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  Future<TokenResponse> fetchToken({
    required String roomCode,
    required String participantName,
    required String identity,
    required RoomType roomType,
    required bool isHost,
  }) async {
    final uri = Uri.parse('$baseUrl/api/token');
    try {
      final response = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'roomCode': roomCode,
              'participantName': participantName,
              'identity': identity,
              'roomType': roomType.id,
              'isHost': isHost,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final body = jsonDecode(response.body);
      if (response.statusCode != 200) {
        final msg = (body is Map && body['error'] != null)
            ? body['error'].toString()
            : 'Token server returned HTTP ${response.statusCode}';
        throw TokenServiceException(msg);
      }

      return TokenResponse(
        token: body['token'] as String,
        url: body['url'] as String,
        roomCode: (body['roomCode'] as String?) ?? roomCode,
        roomType: RoomType.fromId(body['roomType'] as String?),
        role: (body['role'] as String?) ?? (isHost ? 'host' : 'speaker'),
        onStage: body['onStage'] is bool ? body['onStage'] as bool : true,
      );
    } on TokenServiceException {
      rethrow;
    } catch (e) {
      throw TokenServiceException('Cannot reach token server ($baseUrl): $e');
    }
  }

  /// Executes a server-verified host moderation action on LiveKit RoomService.
  Future<void> performHostAction({
    required String hostJwt,
    required String roomCode,
    required String action,
    String? targetIdentity,
    String? trackSid,
  }) async {
    final uri = Uri.parse('$baseUrl/api/host/action');
    final response = await http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $hostJwt',
          },
          body: jsonEncode({
            'roomCode': roomCode,
            'action': action,
            if (targetIdentity != null) 'targetIdentity': targetIdentity,
            if (trackSid != null) 'trackSid': trackSid,
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode != 200) {
      String message = 'Host action failed (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map && decoded['error'] != null) {
          message = decoded['error'].toString();
        }
      } catch (_) {}
      throw TokenServiceException(message);
    }
  }
}
