import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/post.dart';

class ApiService {
  static const String _endpoint = 'https://jsonplaceholder.typicode.com/posts';

  Future<List<Post>> fetchPosts() async {
    try {
      final res = await http.get(Uri.parse(_endpoint));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw Exception('API request failed (${res.statusCode})');
      }

      final decoded = jsonDecode(res.body);
      if (decoded is! List) {
        throw Exception('Unexpected API response');
      }

      return decoded.map((e) => Post.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      rethrow;
    }
  }
}
