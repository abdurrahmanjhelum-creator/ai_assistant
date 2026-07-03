import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  final String _baseUrl = 'https://api.groq.com/openai/v1/chat/completions';
  
  String get _apiKey {
    return const String.fromEnvironment(
      'GROQ_API_KEY'
    
    );
  }

  Future<String> sendMessage(String userMessage, {List<Map<String, dynamic>>? conversationHistory}) async {
    try {
      // 1. Initial System Instructions
      List<Map<String, String>> messages = [
        {
          'role': 'system',
          'content': 'You are SafeX Assist, a helpful and highly intelligent AI companion representing SafeX Solutions (safexsolutions.com). '
                     'SafeX specializes in Cybersecurity, Web & Mobile App Development, and Digital Marketing. '
                     'GUIDELINE: You must answer ANY and EVERY question the user asks you (including coding, general knowledge, creative writing, or casual talk) helpfully and accurately. Do not refuse their questions. '
                     'Maintain a professional, tech-savvy, and supportive tone throughout the conversation. '
                     'Keep responses concise but informative. Use markdown formatting for better readability.'
        }
      ];

      // 2. Safely Process History (Strictly excluding the newly added user message to avoid duplication)
      if (conversationHistory != null && conversationHistory.isNotEmpty) {
        final recentHistory = conversationHistory.length > 10 
            ? conversationHistory.sublist(conversationHistory.length - 10)
            : conversationHistory;
        
        for (var msg in recentHistory) {
          messages.add({
            'role': msg['sender'] == 'user' ? 'user' : 'assistant',
            'content': msg['text'] as String
          });
        }
      }

      // 3. Append the prompt message explicitly
      messages.add({
        'role': 'user',
        'content': userMessage
      });

      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile', 
          'messages': messages,
          'temperature': 0.7,
          'max_tokens': 2048
        }),
      ).timeout(const Duration(seconds: 15)); // Prevents indefinite hanging on bad connections

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes)); // Properly decodes UTF-8 accents/emojis
        if (data['choices'] != null && data['choices'].isNotEmpty) {
          return data['choices'][0]['message']['content'].toString().trim();
        } else {
          return "Error: Empty response payload received from Server.";
        }
      } else {
        final errorData = jsonDecode(response.body);
        final errorMessage = errorData['error']?['message'] ?? 'Unknown system error';
        return "Groq Error (${response.statusCode}): $errorMessage";
      }
    } catch (e) {
      return "Connection Error: Unable to reach the server. Please check your network connection.";
    }
  }
}