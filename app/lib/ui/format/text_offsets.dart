int utf16Length(String text) => text.length;

String utf16Prefix(String text, int utf16Offset) =>
    text.substring(0, utf16Offset);
