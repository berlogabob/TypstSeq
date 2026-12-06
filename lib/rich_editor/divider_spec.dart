/// A `#line(length: 100%, ...)` divider: stroke thickness in pt and dash style.
typedef DividerSpec = ({double thickness, String dash});

/// null unless [source] is a whole `#line(length: 100%...)` call this app can restyle.
DividerSpec? dividerSpec(String source) => throw UnimplementedError();

/// The canonical Typst source for [spec] (solid 1pt is plain `#line(length: 100%)`).
String dividerSource(DividerSpec spec) => throw UnimplementedError();
