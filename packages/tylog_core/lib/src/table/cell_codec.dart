// ignore: unused_import
import 'column_types.dart';
import 'table_data.dart';

final class RemoveProperty {
  const RemoveProperty();
}

/// Returned by [storedValue] for empty text: delete the property.
const removeProperty = RemoveProperty();

String cellText(Object? stored, TableColumn column) =>
    throw UnimplementedError();

Object? storedValue(String text, TableColumn column, {Object? previous}) =>
    throw UnimplementedError();
