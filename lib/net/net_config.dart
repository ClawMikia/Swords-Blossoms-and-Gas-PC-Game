/// Multiplayer configuration.
///
/// ONLINE play uses the Firebase Realtime Database over its REST API (works on Windows desktop and Android with no
/// extra plugins). Create a Firebase project, enable Realtime Database, then paste its URL below, e.g.
///   https://my-project-default-rtdb.firebaseio.com
/// If your database rules require authentication, also enable "Anonymous" sign-in in Firebase Authentication and paste
/// the project's Web API key into [kFirebaseApiKey]. See README_MULTIPLAYER.md for the exact rules.
const String kFirebaseDbUrl = '';
const String kFirebaseApiKey = '';

/// Root node used inside the database.
const String kFirebaseRoot = 'sbg_rooms';

/// LAN ports (TCP for the game, UDP for the "find games on this network" broadcast).
const int kLanTcpPort = 47124;
const int kLanDiscoveryPort = 47123;

/// Protocol version; players with a different version cannot join each other.
const int kNetVersion = 1;

/// Maximum humans in one session (host included).
const int kMaxPlayers = 4;

bool get onlineConfigured => kFirebaseDbUrl.trim().isNotEmpty;
