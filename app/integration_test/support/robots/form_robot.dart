import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'app_robot.dart';

extension FormRobot on AppRobot {
  Future<void> typeInto(String hint, String text) =>
      type(find.widgetWithText(TextField, hint).last, text);
}
