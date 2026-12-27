String appImport(String path) =>
    "import 'package:spendwise/${path.substring('app/lib/'.length)}';\n";
