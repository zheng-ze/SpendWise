import 'package:material_ui/material_ui.dart';
import 'package:spendwise/ui/common/sheets/app_sheet.dart';
import 'package:spendwise/ui/common/sheets/app_sheet_route.dart';

const ValueKey<String> pickerDoneKey = ValueKey('picker-done');

const ValueKey<String> pickerTodayKey = ValueKey('picker-today');

const _headerPadding = EdgeInsets.only(bottom: 8);

const double _headerHeight = kMinInteractiveDimension;

const _titleSpacing = 8.0;

typedef PickerRouteCallback = void Function(ModalRoute<dynamic>);

AppSheetPresentation _phonePresentation(BuildContext context) =>
    AppSheetPresentation.phone;

Future<T?> showPickerAppSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  AppSheetPresentation Function(BuildContext)? presentation,
  void Function(AppSheetRoute<T>)? onRouteCreated,
}) {
  final resolver = presentation ?? _phonePresentation;
  return showAppSheet<T>(
    context,
    presentation: resolver(context),
    presentationResolver: resolver,
    onRouteCreated: onRouteCreated,
    builder: builder,
  );
}

class AppPickerSheet extends StatelessWidget {
  const new({
    required this.title,
    required this.body,
    super.key,
    this.leading,
    this.trailing,
  });

  final String title;
  final Widget body;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final header = AppPickerHeader(
      title: title,
      leading: leading,
      trailing: trailing,
    );
    return AppSheet(
      header: header,
      body: Material(type: MaterialType.transparency, child: body),
    );
  }
}

class AppPickerHeader extends StatelessWidget {
  const new({required this.title, super.key, this.leading, this.trailing});

  final String title;
  final Widget? leading;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleMedium,
    );
    final height = MediaQuery.textScalerOf(context).scale(_headerHeight);

    return Padding(
      padding: _headerPadding,
      child: SizedBox(
        height: height,
        child: NavigationToolbar(
          leading: leading,
          middle: label,
          trailing: trailing,
          middleSpacing: _titleSpacing,
        ),
      ),
    );
  }
}
