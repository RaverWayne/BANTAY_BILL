import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  Future<String> extractTextFromImage(String imagePath) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizedText = await _textRecognizer.processImage(inputImage);
    return recognizedText.text;
  }

  String? extractBestMeterNumber(String text) {
    final cleanedText = text
        .replaceAll(',', '')
        .replaceAll('O', '0')
        .replaceAll('o', '0')
        .replaceAll('I', '1')
        .replaceAll('l', '1');

    final matches = RegExp(r'\d+(?:\.\d+)?')
        .allMatches(cleanedText)
        .map((match) => match.group(0))
        .whereType<String>()
        .toList();

    if (matches.isEmpty) return null;

    final candidates = matches.where((number) {
      final value = double.tryParse(number);
      if (value == null) return false;

      final digitCount = number.replaceAll('.', '').length;

      if (digitCount < 3) return false;
      if (digitCount > 8) return false;
      if (value <= 0) return false;

      return true;
    }).toList();

    if (candidates.isEmpty) {
      matches.sort((a, b) => b.length.compareTo(a.length));
      return matches.first;
    }

    candidates.sort((a, b) {
      final aDigits = a.replaceAll('.', '').length;
      final bDigits = b.replaceAll('.', '').length;

      if (aDigits != bDigits) {
        return bDigits.compareTo(aDigits);
      }

      final aValue = double.tryParse(a) ?? 0;
      final bValue = double.tryParse(b) ?? 0;

      return bValue.compareTo(aValue);
    });

    return candidates.first;
  }

  List<String> extractMeterNumberCandidates(String text) {
    final cleanedText = text
        .replaceAll(',', '')
        .replaceAll('O', '0')
        .replaceAll('o', '0')
        .replaceAll('I', '1')
        .replaceAll('l', '1');

    final matches = RegExp(r'\d+(?:\.\d+)?')
        .allMatches(cleanedText)
        .map((match) => match.group(0))
        .whereType<String>()
        .toList();

    final candidates = matches.where((number) {
      final value = double.tryParse(number);
      if (value == null) return false;

      final digitCount = number.replaceAll('.', '').length;

      return digitCount >= 3 && digitCount <= 8 && value > 0;
    }).toList();

    candidates.sort((a, b) {
      final aDigits = a.replaceAll('.', '').length;
      final bDigits = b.replaceAll('.', '').length;

      if (aDigits != bDigits) {
        return bDigits.compareTo(aDigits);
      }

      final aValue = double.tryParse(a) ?? 0;
      final bValue = double.tryParse(b) ?? 0;

      return bValue.compareTo(aValue);
    });

    return candidates;
  }

  void dispose() {
    _textRecognizer.close();
  }
}