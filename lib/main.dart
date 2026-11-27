import 'package:flutter/material.dart';

import 'app.dart';
import 'core/router/app_router.dart';
import 'injection.dart';

void main() {
  configureDependencies();
  runApp(PokedexApp(router: createAppRouter()));
}
