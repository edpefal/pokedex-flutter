import 'package:flutter/material.dart';

import 'app.dart';
import 'core/router/app_router.dart';

void main() {
  runApp(PokedexApp(router: createAppRouter()));
}
