import 'app_robot.dart';

extension EntryRobot on AppRobot {
  Future<void> addEntry({
    required String name,
    required String amount,
    String? category,
    String? account,
    String? kind,
  }) async {
    await startEntry();
    if (kind != null) await tapText(kind);
    await enterAmount(amount);
    await enterName(name);
    if (category != null) await choose('category', category);
    if (account != null) await choose('account', account);
    await saveEntry();
  }

  Future<void> addTransfer({
    required String name,
    required String amount,
    required String from,
    required String to,
    String? pocket,
  }) async {
    await startEntry();
    await tapText('Transfer');
    await enterAmount(amount);
    await enterName(name);
    await choose('from', from);
    if (pocket == null) {
      await choose('to', to);
    } else {
      await choosePocket('to', to, pocket);
    }
    await saveEntry();
  }

  Future<void> openEntry(String name) async {
    await searchHistory(name);
    await tapLast(shownText(name));
  }

  Future<void> updateEntry() => tapText('Update entry');
}
