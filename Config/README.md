# Local API token

Busgo reads the city/Kentkart token from the generated Info.plist key `LutskBusAPIToken`, which is populated by the build setting `LUTSK_BUS_API_TOKEN`.

For local development, copy `Local.example.xcconfig` to `Local.xcconfig`, set the token, and attach that file to the app target's Debug/Release configuration in Xcode. You can also set `LUTSK_BUS_API_TOKEN` directly as a user-defined build setting on the Busgo target.

`Local.xcconfig` is ignored by Git and should not be committed.
