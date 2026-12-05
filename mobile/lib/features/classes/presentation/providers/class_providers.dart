import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/dio_provider.dart';
import '../../data/datasources/class_remote_data_source.dart';
import '../../domain/entities/school_class.dart';

final classRemoteDataSourceProvider = Provider<ClassRemoteDataSource>(
  (ref) => DioClassRemoteDataSource(ref.watch(dioProvider)),
);

/// Daftar kelas untuk dropdown onboarding.
final schoolClassesProvider = FutureProvider<List<SchoolClass>>((ref) async {
  try {
    return await ref.watch(classRemoteDataSourceProvider).getClasses();
  } on AppException catch (e) {
    throw mapExceptionToFailure(e);
  }
});
