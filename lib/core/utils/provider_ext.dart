import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Safe optional Provider lookups for widgets/helpers that may render in
/// isolated widget tests without every app-level provider mounted.
extension OptionalProviderContext on BuildContext {
  T? maybeRead<T>() {
    try {
      return Provider.of<T>(this, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  T? maybeWatch<T>() {
    try {
      return watch<T>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}
