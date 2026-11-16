import '../../models/enums.dart';
import '../localization/app_localizations.dart';

/// Result of the on-device multilingual issue parser.
class ParsedIssue {
  const ParsedIssue({
    required this.detectedLanguage,
    required this.category,
    required this.confidence,
    required this.urgencyScore,
    required this.description,
    required this.keywords,
    required this.durationDays,
  });

  final AppLanguage detectedLanguage;
  final AssetCategory? category;
  final double confidence;
  final int urgencyScore;
  final String description;
  final List<String> keywords;
  final int? durationDays;

  bool get hasCategory => category != null;

  String get urgencyLabel {
    if (urgencyScore >= 8) return 'Critical';
    if (urgencyScore >= 6) return 'High';
    if (urgencyScore >= 4) return 'Moderate';
    return 'Low';
  }
}

/// A deterministic, offline NLP layer purpose-built for rural civic complaints.
/// It recognises Kannada, Hindi, Tamil, Telugu and English keywords, infers the
/// infrastructure category, and scores urgency from language cues and duration.
class IssueParser {
  const IssueParser._();

  static const Map<AssetCategory, List<String>> _categoryKeywords = {
    AssetCategory.water: [
      'water', 'tap', 'borewell', 'bore well', 'pipe', 'pipeline', 'drinking', 'tank',
      'hand pump', 'well', 'leak', 'leaking', 'no water',
      'ನೀರು', 'ನಳ', 'ಪೈಪ್', 'ಬೋರ್', 'ಬಾವಿ', 'ಟ್ಯಾಂಕ್', 'ಸೋರಿಕೆ',
      'पानी', 'नल', 'पाइप', 'बोरवेल', 'कुआँ', 'टंकी', 'रिसाव', 'जल',
      'தண்ணீர்', 'குழாய்', 'கிணறு', 'தொட்டி', 'கசிவு',
      'నీరు', 'కుళాయి', 'పైపు', 'బావి', 'ట్యాంక్', 'లీక్',
    ],
    AssetCategory.power: [
      'power', 'electricity', 'electric', 'transformer', 'current', 'street light',
      'streetlight', 'wire', 'pole', 'shock', 'outage', 'blackout',
      'ವಿದ್ಯುತ್', 'ಟ್ರಾನ್ಸ್ಫಾರ್ಮರ್', 'ದೀಪ', 'ತಂತಿ', 'ಕಂಬ', 'ಶಾಕ್',
      'बिजली', 'ट्रांसफार्मर', 'तार', 'खंभा', 'करंट', 'अंधेरा',
      'மின்சாரம்', 'மின்மாற்றி', 'விளக்கு', 'கம்பி', 'மின் தடை',
      'విద్యుత్', 'ట్రాన్స్ఫార్మర్', 'దీపం', 'వైరు', 'కరెంట్',
    ],
    AssetCategory.roads: [
      'road', 'pothole', 'street', 'highway', 'path', 'tar', 'asphalt', 'speed breaker',
      'ರಸ್ತೆ', 'ಗುಂಡಿ', 'ಹಾದಿ', 'ಟಾರ್',
      'सड़क', 'सडक', 'गड्ढा', 'रास्ता', 'टार',
      'சாலை', 'பள்ளம்', 'வழி',
      'రోడ్డు', 'గుంత', 'దారి',
    ],
    AssetCategory.sanitation: [
      'drain', 'drainage', 'garbage', 'waste', 'toilet', 'sewage', 'sewer', 'manhole',
      'stink', 'smell', 'overflow', 'mosquito', 'open defecation',
      'ಚರಂಡಿ', 'ಕಸ', 'ಶೌಚಾಲಯ', 'ಒಳಚರಂಡಿ', 'ಮ್ಯಾನ್ಹೋಲ್', 'ದುರ್ವಾಸನೆ', 'ಸೊಳ್ಳೆ',
      'नाली', 'कचरा', 'शौचालय', 'सीवर', 'मैनहोल', 'बदबू', 'मच्छर',
      'வடிகால்', 'குப்பை', 'கழிப்பறை', 'கழிவுநீர்', 'துர்நாற்றம்', 'கொசு',
      'మురుగు', 'చెత్త', 'మరుగుదొడ్డి', 'మురుగునీరు', 'దుర్వాసన', 'దోమలు',
    ],
    AssetCategory.solar: [
      'solar', 'panel', 'battery', 'inverter', 'microgrid', 'renewable',
      'ಸೌರ', 'ಸೋಲಾರ್', 'ಪ್ಯಾನಲ್', 'ಬ್ಯಾಟರಿ', 'ಇನ್ವರ್ಟರ್',
      'सौर', 'सोलर', 'पैनल', 'बैटरी', 'इनवर्टर',
      'சூரிய', 'சோலார்', 'பேனல்', 'பேட்டரி',
      'సోలార్', 'ప్యానెల్', 'బ్యాటరీ', 'ఇన్వర్టర్',
    ],
    AssetCategory.schools: [
      'school', 'classroom', 'teacher', 'student', 'anganwadi', 'roof', 'bench', 'desk',
      'ಶಾಲೆ', 'ತರಗತಿ', 'ಶಿಕ್ಷಕ', 'ಮಕ್ಕಳು', 'ಅಂಗನವಾಡಿ', 'ಛಾವಣಿ',
      'स्कूल', 'विद्यालय', 'कक्षा', 'शिक्षक', 'बच्चे', 'आंगनवाड़ी', 'छत',
      'பள்ளி', 'வகுப்பு', 'ஆசிரியர்', 'குழந்தைகள்', 'அங்கன்வாடி', 'கூரை',
      'పాఠశాల', 'తరగతి', 'ఉపాధ్యాయుడు', 'పిల్లలు', 'అంగన్వాడీ', 'పైకప్పు',
    ],
    AssetCategory.bridges: [
      'bridge', 'culvert', 'footbridge', 'crossing', 'parapet', 'railing',
      'ಸೇತುವೆ', 'ಕಲ್ವರ್ಟ್', 'ಸಂಚಾರ', 'ರೇಲಿಂಗ್',
      'पुल', 'पुलिया', 'कलवर्ट', 'रेलिंग',
      'பாலம்', 'சிறுபாலம்', 'கடப்பு', 'தடுப்பு',
      'వంతెన', 'కల్వర్ట్', 'దాటుకోవడం', 'రైలింగ్',
    ],
  };

  static const Map<String, int> _urgencyKeywords = {
    'urgent': 3, 'emergency': 3, 'danger': 3, 'dangerous': 3, 'accident': 3,
    'fire': 3, 'collapse': 3, 'collapsed': 3, 'electrocution': 4, 'shock': 3,
    'burst': 2, 'overflow': 2, 'flood': 3, 'no water': 3, 'since 3 days': 2,
    'children': 1, 'hospital': 2, 'school': 1, 'death': 4, 'injury': 3,
    'ತುರ್ತು': 3, 'ಅಪಾಯ': 3, 'ಅಪಘಾತ': 3, 'ಬೆಂಕಿ': 3, 'ಕುಸಿತ': 3, 'ಸೋರಿಕೆ': 2,
    'ಮಕ್ಕಳು': 1, 'ಶಾಲೆ': 1, 'ವಿಷ': 3,
    'जल्दी': 2, 'तुरंत': 3, 'खतरा': 3, 'दुर्घटना': 3, 'आग': 3, 'ढह': 3,
    'बच्चे': 1, 'स्कूल': 1, 'बाढ़': 3, 'जहर': 3,
    'அவசரம்': 3, 'ஆபத்து': 3, 'விபத்து': 3, 'தீ': 3, 'இடிந்து': 3, 'வெள்ளம்': 3,
    'குழந்தைகள்': 1, 'பள்ளி': 1,
    'అత్యవసరం': 3, 'ప్రమాదం': 3, 'ప్రమాదకరం': 3, 'ప్రమాదము': 3, 'అగ్ని': 3,
    'కూలిపోయింది': 3, 'వరద': 3, 'పిల్లలు': 1, 'పాఠశాల': 1,
  };

  static ParsedIssue parse(String raw) {
    final text = raw.trim();
    final normalized = text.toLowerCase();
    final detectedLanguage = detectLanguage(text);

    var bestCategory = AssetCategory.water;
    var bestScore = 0;
    final matched = <String>[];

    _categoryKeywords.forEach((category, words) {
      var score = 0;
      for (final word in words) {
        if (_contains(normalized, word)) {
          score += word.length > 6 ? 2 : 1;
          if (!matched.contains(word)) matched.add(word);
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestCategory = category;
      }
    });

    var urgency = 2;
    final urgencyHits = <String>[];
    _urgencyKeywords.forEach((word, weight) {
      if (_contains(normalized, word)) {
        urgency += weight;
        urgencyHits.add(word);
      }
    });

    final durationMatch = RegExp(
      r'(\d+)\s*(day|days|ದಿನ|दिन|நாள்|రోజు|రోజుల)',
      caseSensitive: false,
    ).firstMatch(normalized);
    final durationDays = durationMatch != null
        ? int.tryParse(durationMatch.group(1) ?? '')
        : null;
    if (durationDays != null) {
      if (durationDays >= 7) {
        urgency += 3;
      } else if (durationDays >= 3) {
        urgency += 2;
      } else if (durationDays >= 1) {
        urgency += 1;
      }
    }

    final exclamations = RegExp(r'[!]').allMatches(text).length;
    urgency += exclamations.clamp(0, 2);

    if (bestCategory == AssetCategory.power && _contains(normalized, 'wire')) {
      urgency += 1;
    }
    if (text.length > 140) urgency += 1;

    urgency = urgency.clamp(1, 10);

    final keywords = <String>[...matched.take(6), ...urgencyHits.take(4)];
    final confidence = bestScore == 0
        ? 0.0
        : (0.55 + (bestScore * 0.1)).clamp(0.55, 0.97);

    return ParsedIssue(
      detectedLanguage: detectedLanguage,
      category: bestScore == 0 ? null : bestCategory,
      confidence: confidence.toDouble(),
      urgencyScore: urgency,
      description: _cleanDescription(text),
      keywords: keywords,
      durationDays: durationDays,
    );
  }

  static bool _contains(String text, String word) {
    if (word.contains(' ')) return text.contains(word);
    if (RegExp(r'^[a-zA-Z]+$').hasMatch(word)) {
      return RegExp('\\b${RegExp.escape(word)}\\b').hasMatch(text);
    }
    return text.contains(word);
  }

  static String _cleanDescription(String text) {
    var cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) return cleaned;
    cleaned = cleaned[0].toUpperCase() + cleaned.substring(1);
    if (cleaned.length > 420) {
      cleaned = '${cleaned.substring(0, 417)}…';
    }
    return cleaned;
  }

  static AppLanguage detectLanguage(String text) {
    var kannada = 0;
    var hindi = 0;
    var tamil = 0;
    var telugu = 0;

    for (final rune in text.runes) {
      if (rune >= 0x0C80 && rune <= 0x0CFF) {
        kannada++;
      } else if (rune >= 0x0900 && rune <= 0x097F) {
        hindi++;
      } else if (rune >= 0x0B80 && rune <= 0x0BFF) {
        tamil++;
      } else if (rune >= 0x0C00 && rune <= 0x0C7F) {
        telugu++;
      }
    }

    final maxCount = [kannada, hindi, tamil, telugu].reduce((a, b) => a > b ? a : b);
    if (maxCount == 0) return AppLanguage.english;
    if (maxCount == kannada) return AppLanguage.kannada;
    if (maxCount == hindi) return AppLanguage.hindi;
    if (maxCount == tamil) return AppLanguage.tamil;
    return AppLanguage.telugu;
  }

  /// Human-readable category label in the complaint's own language where
  /// possible; falls back to the canonical English label.
  static String categoryLabel(AssetCategory category, AppLanguage language) {
    const labels = {
      AppLanguage.kannada: {
        AssetCategory.water: 'ನೀರು',
        AssetCategory.power: 'ವಿದ್ಯುತ್',
        AssetCategory.roads: 'ರಸ್ತೆ',
        AssetCategory.sanitation: 'ನೈರ್ಮಲ್ಯ',
        AssetCategory.solar: 'ಸೌರ',
        AssetCategory.schools: 'ಶಾಲೆ',
        AssetCategory.bridges: 'ಸೇತುವೆ',
      },
      AppLanguage.hindi: {
        AssetCategory.water: 'पानी',
        AssetCategory.power: 'बिजली',
        AssetCategory.roads: 'सड़क',
        AssetCategory.sanitation: 'स्वच्छता',
        AssetCategory.solar: 'सौर',
        AssetCategory.schools: 'स्कूल',
        AssetCategory.bridges: 'पुल',
      },
      AppLanguage.tamil: {
        AssetCategory.water: 'தண்ணீர்',
        AssetCategory.power: 'மின்சாரம்',
        AssetCategory.roads: 'சாலை',
        AssetCategory.sanitation: 'சுத்தம்',
        AssetCategory.solar: 'சூரிய',
        AssetCategory.schools: 'பள்ளி',
        AssetCategory.bridges: 'பாலம்',
      },
      AppLanguage.telugu: {
        AssetCategory.water: 'నీరు',
        AssetCategory.power: 'విద్యుత్',
        AssetCategory.roads: 'రోడ్డు',
        AssetCategory.sanitation: 'పరిశుభ్రత',
        AssetCategory.solar: 'సోలార్',
        AssetCategory.schools: 'పాఠశాల',
        AssetCategory.bridges: 'వంతెన',
      },
    };
    return labels[language]?[category] ?? category.label;
  }
}
