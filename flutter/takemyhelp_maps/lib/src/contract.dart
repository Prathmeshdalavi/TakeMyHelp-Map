import 'package:takemyhelp_maps_host/takemyhelp_maps_host.dart';

/// The host contract version this package was written for.
const int takemyhelpMapsContractVersion = 1;

/// False when the app's host side speaks another version; the app should then keep its own screens.
bool get isMapsContractCompatible =>
    mapsContractVersion == takemyhelpMapsContractVersion;
