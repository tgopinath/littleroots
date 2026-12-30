import 'dart:ui';

import 'package:littleroots/app/state.dart';

import 'all_activities.dart';

void main() => checkAll('tablet, labels and high contrast', const Size(1024, 1366), access: const Access(labels: true, contrast: true));
