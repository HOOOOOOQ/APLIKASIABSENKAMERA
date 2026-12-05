import 'package:dio/dio.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../domain/entities/school_class.dart';

class SchoolClassModel extends SchoolClass {
  const SchoolClassModel({
    required super.id,
    required super.name,
    super.level,
    super.major,
  });

  factory SchoolClassModel.fromJson(Map<String, dynamic> json) =>
      SchoolClassModel(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        name: json['name'] as String? ?? '',
        level: json['level'] as String?,
        major: json['major'] as String?,
      );
}

abstract class ClassRemoteDataSource {
  Future<List<SchoolClassModel>> getClasses();
}

class DioClassRemoteDataSource implements ClassRemoteDataSource {
  DioClassRemoteDataSource(this._dio);

  final Dio _dio;

  @override
  Future<List<SchoolClassModel>> getClasses() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/classes');
      final data = response.data?['data'];
      final classes = data is Map ? data['classes'] : null;
      if (classes is! List) return const [];
      return classes
          .whereType<Map<String, dynamic>>()
          .map(SchoolClassModel.fromJson)
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    } on AppException {
      rethrow;
    }
  }
}
