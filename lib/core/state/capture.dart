import 'package:flutter/foundation.dart';

/// True while a store capture is being rendered.
///
/// A frame is a picture of the app, and an ad is not the app: in a debug or
/// proof build the creative is Google's test ad, which is a picture of a
/// different app, and on a real unit it is a creative nobody chose to put in a
/// store screenshot. So the widgets that draw an ad refuse under this, in the
/// widget rather than in the config, because a config flag is the thing that is
/// accidentally true.
///
/// A compile-time define, and a release build can never be a capture: both
/// halves matter, because a release build that honoured the define would simply
/// stop serving ads.
const bool captureMode =
    bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;
