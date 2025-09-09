import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String _baseUrl = 'https://notesmedia.in/api';

  // Fetches the details for a specific topic
  Future<Map<String, dynamic>> fetchTopicDetails({
    required int courseId,
    required String topicNameId,
  }) async {
    final uri = Uri.parse(
        '$_baseUrl/get_topic_details?course_id=$courseId&topic_name_id=$topicNameId');
    try {
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          return data['data'];
        } else {
          throw Exception(data['message'] ?? 'Failed to load topic data.');
        }
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      // Re-throw a more specific error for the UI to handle
      throw Exception('Could not connect to the server. Please check your connection.');
    }
  }

  // Gets AI-powered insights for a given prompt and context
  Future<String> getAiInsight({
    required String prompt,
    required String context, // The HTML content of the topic
    List<Map<String, String>> history = const [],
  }) async {
    final uri = Uri.parse('$_baseUrl/v1-ai');
    final headers = {'Content-Type': 'application/json'};

    // Construct a detailed prompt for better AI responses
    final fullPrompt = """
      Based on the following context, please answer the user's question.
      
      --- CONTEXT ---
      $context
      --- END CONTEXT ---
      
      User's Question: "$prompt"
    """;

    final body = jsonEncode({
      'prompt': fullPrompt,
      'history': history,
    });

    try {
      final response = await http.post(uri, headers: headers, body: body);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['response'] != null) {
          return data['response'];
        } else {
          throw Exception(data['error'] ?? 'Invalid response from AI.');
        }
      } else {
        throw Exception('AI server error: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Failed to get AI insight. Please try again.');
    }
  }
}