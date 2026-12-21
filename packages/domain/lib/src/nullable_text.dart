const nullText = 'null';

String nullableText(Object? value) => value == null ? nullText : '$value';
