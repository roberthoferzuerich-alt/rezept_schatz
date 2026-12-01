import 'http_overrides_stub.dart'
    if (dart.library.io) 'http_overrides_io.dart' as overrides;

void configureHttpOverrides() {
  overrides.configureHttpOverrides();
}
