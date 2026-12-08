import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';

class LocationOption {
  const LocationOption({required this.id, required this.name, this.parentId});

  final String id;
  final String name;
  final String? parentId;
}

abstract final class SuggestionMockData {
  static const countries = [LocationOption(id: 'ir', name: 'ایران')];

  static const cities = [
    LocationOption(id: 'tehran', name: 'تهران', parentId: 'ir'),
    LocationOption(id: 'isfahan', name: 'اصفهان', parentId: 'ir'),
  ];

  static const regions = [
    LocationOption(id: 'teh-r1', name: 'منطقه ۱', parentId: 'tehran'),
    LocationOption(id: 'teh-r2', name: 'منطقه ۲', parentId: 'tehran'),
    LocationOption(id: 'isf-r1', name: 'منطقه ۱', parentId: 'isfahan'),
  ];

  static const neighborhoods = [
    LocationOption(id: 'teh-n1', name: 'زعفرانیه', parentId: 'teh-r1'),
    LocationOption(id: 'teh-n2', name: 'ولنجک', parentId: 'teh-r1'),
    LocationOption(id: 'teh-n3', name: 'صادقیه', parentId: 'teh-r2'),
  ];

  static const domainByType = {
    SuggestionType.newLaw: ['قانون‌گذاری', 'حقوقی'],
    SuggestionType.amendLaw: ['حقوقی', 'اصلاح قوانین'],
    SuggestionType.repealLaw: ['حقوقی', 'بازنگری'],
    SuggestionType.publicServiceImprovement: ['شهری', 'خدمات عمومی'],
    SuggestionType.problemAndSolution: ['اجتماعی', 'مشارکت مردمی'],
  };

  /// نگاشت حوزه‌های مرتبط با نوع پیشنهاد بر اساس تحلیل اکتشافی محلی
  /// (ترکیب نوع پیشنهاد، قلمرو جغرافیایی و دسته‌بندی موضوعی).
  static List<String> resolveRelatedDomains(SuggestionType type) {
    return List<String>.from(domainByType[type] ?? const ['عمومی']);
  }
}
