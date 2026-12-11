// Study Groups: upload a photo to a group chat (multipart form).

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../core/api_client.dart';
import '../core/constants.dart';
import '../core/storage.dart';
import '../models/study_group.dart';

class GroupImageUpload {
  static Future<GroupMessage> send({
    required int groupId,
    required Uint8List bytes,
    required String filename,
    String caption = '',
  }) async {
    final uri = Uri.parse('${AppConstants.baseUrl}/groups/$groupId/images');
    final req = http.MultipartRequest('POST', uri);
    final token = AppStorage.getToken();
    if (token != null) req.headers['Authorization'] = 'Bearer $token';
    if (caption.trim().isNotEmpty) req.fields['caption'] = caption.trim();
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));

    http.Response res;
    try {
      final streamed = await req.send().timeout(const Duration(seconds: 60));
      res = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw ApiException('Connection timed out. Please try again.');
    } catch (_) {
      throw ApiException('Unable to connect to server. Check your internet.');
    }

    dynamic body;
    try {
      body = jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      body = null;
    }
    if (res.statusCode >= 200 && res.statusCode < 300 && body is Map) {
      return GroupMessage.fromJson(Map<String, dynamic>.from(body));
    }
    String msg = 'Could not send the photo.';
    if (body is Map && body['detail'] is String) {
      msg = body['detail'] as String;
    } else if (res.statusCode == 413) {
      msg = 'That photo is too large (max 5 MB).';
    }
    throw ApiException(msg, statusCode: res.statusCode);
  }
}
