import 'package:material_ui/material_ui.dart';

import 'package:spendwise/ui/common/pickers/app_picker_sheet.dart';
import 'package:spendwise/ui/common/pickers/choice_tile.dart';

const _titleLabel = 'Ends';

const _neverLabel = 'Never';

const _chooseDateLabel = 'Choose date';

enum EndsChoice { never, chooseDate }

Future<EndsChoice?> showEndsChoiceSheet({
  required BuildContext context,
  required bool hasEndDate,
  PickerRouteCallback? onRouteCreated,
}) {
  final never = ChoiceTile<EndsChoice>(
    label: _neverLabel,
    value: EndsChoice.never,
    selected: !hasEndDate,
  );
  final chooseDate = ChoiceTile<EndsChoice>(
    label: _chooseDateLabel,
    value: EndsChoice.chooseDate,
    selected: hasEndDate,
  );
  final sheet = AppPickerSheet(
    title: _titleLabel,
    body: Column(children: [never, chooseDate]),
  );
  return showPickerAppSheet<EndsChoice>(
    context,
    onRouteCreated: onRouteCreated,
    builder: (_) => sheet,
  );
}
