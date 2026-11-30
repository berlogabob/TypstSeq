enum ColumnType { text, number, date, checkbox, select, multiSelect, email, url, relation }

ColumnType detectColumnType(List<String> values) => throw UnimplementedError();

DateTime? parseTableDate(String value) => throw UnimplementedError();

String formatTableDate(DateTime date, List<String> columnValues) => throw UnimplementedError();

List<String> splitMultiSelect(String value) => throw UnimplementedError();

String joinMultiSelect(List<String> values) => throw UnimplementedError();

({String name, String? link}) parseRelation(String value) => throw UnimplementedError();

int compareCells(String a, String b, ColumnType type) => throw UnimplementedError();
