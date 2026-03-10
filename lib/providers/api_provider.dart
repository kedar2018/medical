import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api.dart';

final apiProvider = Provider<ApiClient>((ref) {
  return ApiClient.create();
});
