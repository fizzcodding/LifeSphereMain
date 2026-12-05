import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/medicine/prescription_medication.dart';
import 'prescription_image_pipeline.dart';

class PrescriptionScanResult {
  final List<PrescriptionMedication> medications;
  final String rawText;
  final String method;

  const PrescriptionScanResult({
    required this.medications,
    required this.rawText,
    required this.method,
  });
}

enum PrescriptionScanErrorType {
  network,
  api,
  emptyText,
  noMedications,
  malformed,
}

class PrescriptionScanException implements Exception {
  final PrescriptionScanErrorType type;
  final String userMessage;

  const PrescriptionScanException(this.type, this.userMessage);

  @override
  String toString() => userMessage;
}

class PrescriptionOcrService {
  PrescriptionOcrService._();

  static const _geminiKey = String.fromEnvironment('GEMINI_API_KEY');

  static const _endpoint =
      'https://generativelanguage.googleapis.com/v1beta/models/'
      'gemini-2.0-flash:generateContent';

  static Future<PrescriptionScanResult> scan(Uint8List imageBytes) async {
    if (_geminiKey.isEmpty) {
      throw const PrescriptionScanException(
        PrescriptionScanErrorType.api,
        'Prescription scanning is not configured on this build. '
        'Use manual entry instead.',
      );
    }

    String method = 'original photo';
    List<PrescriptionMedication>? structured;

    try {
      final processed = await PrescriptionImagePipeline.process(imageBytes);
      method = processed.method;
      structured = await _extract(processed.png, mimeType: 'image/png');
    } on PrescriptionScanException catch (e) {
      if (e.type == PrescriptionScanErrorType.network ||
          e.type == PrescriptionScanErrorType.api) {
        rethrow;
      }
    } catch (_) {}

    var validated = structured == null ? <PrescriptionMedication>[] : _validate(structured);

    if (validated.isEmpty) {
      method = 'original color fallback';
      final fallback = await _extract(
        imageBytes,
        mimeType: _detectMimeType(imageBytes),
      );
      if (fallback != null && fallback.isNotEmpty) {
        validated = _validate(fallback);
      }
    }

    if (validated.isEmpty) {
      throw const PrescriptionScanException(
        PrescriptionScanErrorType.noMedications,
        'No medications could be read from this image. Try retaking the '
        'photo in better light, or add the medicine manually.',
      );
    }

    return PrescriptionScanResult(
      medications: validated,
      rawText: _lastRawText,
      method: method,
    );
  }

  static String _lastRawText = '';

  static String _detectMimeType(Uint8List bytes) {
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    return 'image/jpeg';
  }

  static Future<List<PrescriptionMedication>?> _extract(
    Uint8List imageBytes, {
    required String mimeType,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$_endpoint?key=$_geminiKey'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': _prompt},
                    {
                      'inline_data': {
                        'mime_type': mimeType,
                        'data': base64Encode(imageBytes),
                      },
                    },
                  ],
                },
              ],
              'generationConfig': {
                'temperature': 0.1,
                'maxOutputTokens': 2048,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 60));

      if (res.statusCode != 200) {
        throw PrescriptionScanException(
          PrescriptionScanErrorType.api,
          'Prescription reading service returned an error '
          '(${res.statusCode}). Please try again or use manual entry.',
        );
      }

      final data = jsonDecode(res.body);
      final candidates = data['candidates'];
      if (candidates is! List || candidates.isEmpty) {
        throw const PrescriptionScanException(
          PrescriptionScanErrorType.api,
          'The prescription could not be processed. Please try again.',
        );
      }

      final parts = candidates[0]['content']?['parts'];
      if (parts is! List || parts.isEmpty) {
        throw const PrescriptionScanException(
          PrescriptionScanErrorType.api,
          'The prescription could not be processed. Please try again.',
        );
      }

      final text = parts.map((p) => p['text'] ?? '').join();
      _lastRawText = text;
      return _parseJsonList(text);
    } on TimeoutException {
      throw const PrescriptionScanException(
        PrescriptionScanErrorType.network,
        'Reading the prescription timed out. Check your connection and try '
        'again, or use manual entry.',
      );
    } on PrescriptionScanException {
      rethrow;
    } catch (_) {
      throw const PrescriptionScanException(
        PrescriptionScanErrorType.network,
        'Could not reach the prescription reading service. Check your '
        'connection and try again, or use manual entry.',
      );
    }
  }

  static const _prompt = '''
You are a pharmacy assistant transcribing a photo of a medical prescription.
Read the image and extract every medicine entry you can see.

STRICT RULES:
- Output ONLY a JSON array, no markdown, no commentary.
- Each element: {"name": "...", "dosage": "...", "frequency": "...", "duration": "...", "instructions": "...", "timing": "", "quantity": "", "confidence": 0.0}
- name: medicine name exactly as written (keep Bengali text in Bengali).
- dosage: strength like "500 mg" or volume like "5 ml".
- frequency: as written, e.g. "1+0+1", "twice daily", "every 8 hours".
- duration: as written, e.g. "7 days", "1 month".
- instructions: extra doctor instructions, e.g. "after food".
- timing: meal relation, one of "before breakfast", "after breakfast", "before lunch", "after lunch", "before dinner", "after dinner", or "".
- quantity: only if a quantity is explicitly written.
- confidence: your reading confidence for THIS medicine from 0.0 to 1.0.
- If a field is unreadable or absent, output "" for it. NEVER guess or invent values.
- If the image contains no medicine entries, output [].
- Ignore doctor names, clinic letterheads, patient details, dates, and signatures.''';

  static List<PrescriptionMedication>? _parseJsonList(String text) {
    final start = text.indexOf('[');
    final end = text.lastIndexOf(']');
    if (start < 0 || end <= start) return null;
    final body = text.substring(start, end + 1);
    try {
      final decoded = jsonDecode(body);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map>()
          .map((m) => _fromMap(Map<String, dynamic>.from(m)))
          .whereType<PrescriptionMedication>()
          .toList();
    } on FormatException {
      return null;
    }
  }

  static PrescriptionMedication? _fromMap(Map<String, dynamic> m) {
    String str(Object? key) => (m[key] ?? '').toString().trim();

    final name = str('name');
    if (name.isEmpty) return null;

    final confidence = double.tryParse('${m['confidence']}') ?? 0;
    final uncertain = <String>{};
    void check(String field, String value) {
      if (value.isEmpty && confidence < 0.75) {
        uncertain.add(field);
      }
    }

    final dosage = str('dosage');
    final frequency = str('frequency');
    final duration = str('duration');
    final instructions = str('instructions');
    final timing = str('timing');
    final quantity = str('quantity');
    check('dosage', dosage);
    check('frequency', frequency);
    check('duration', duration);
    check('instructions', instructions);
    check('timing', timing);
    check('quantity', quantity);

    return PrescriptionMedication(
      name: name,
      dosage: dosage,
      frequency: frequency,
      duration: duration,
      instructions: instructions,
      timing: timing,
      quantity: quantity,
      confidence: confidence.clamp(0, 1),
      uncertainFields: uncertain,
    );
  }

  static List<PrescriptionMedication> _validate(
    List<PrescriptionMedication> meds,
  ) {
    final namePattern =
        RegExp(r"^[\p{L}\p{M}\p{N}][\p{L}\p{M}\p{N}\s\.\-'/()+&,%]*$",
            unicode: true);
    return meds
        .where((m) => m.name.length >= 2 && namePattern.hasMatch(m.name))
        .toList();
  }

  @visibleForTesting
  static List<PrescriptionMedication>? parseJsonListForTest(String text) =>
      _parseJsonList(text);

  @visibleForTesting
  static List<PrescriptionMedication> validateForTest(
          List<PrescriptionMedication> meds) =>
      _validate(meds);
}
