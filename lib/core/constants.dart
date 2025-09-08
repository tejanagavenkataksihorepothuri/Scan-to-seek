class AppConstants {
  static const String appName = 'Scan to Seek';
  static const String appVersion = '1.0.0';
  
  // Firebase Collection Names
  static const String usersCollection = 'users';
  static const String eventsCollection = 'events';
  static const String treasureHuntsCollection = 'treasure_hunts';
  static const String submissionsCollection = 'submissions';
  static const String qrCodesCollection = 'qr_codes';
  static const String codingChallengesCollection = 'coding_challenges';
  static const String teamSessionsCollection = 'team_sessions';
  static const String leaderboardsCollection = 'leaderboards';
  
  // User Roles
  static const String adminRole = 'admin';
  static const String coordinatorRole = 'coordinator';
  static const String teamRole = 'team';
  
  // Question Types
  static const String mcqType = 'mcq';
  static const String booleanType = 'boolean';
  static const String textType = 'text';
  static const String imageType = 'image';
  static const String codeType = 'code';
  static const String locationType = 'location';
  
  // Hunt Status
  static const String draftStatus = 'draft';
  static const String activeStatus = 'active';
  static const String completedStatus = 'completed';
  
  // Submission Status
  static const String inProgressStatus = 'in_progress';
  static const String submissionCompletedStatus = 'completed';
  static const String abandonedStatus = 'abandoned';
  
  // Colors
  static const int primaryBlue = 0xFF1E3A8A;
  static const int accentGold = 0xFFFFD700;
  static const int successGreen = 0xFF10B981;
  static const int errorRed = 0xFFEF4444;
  static const int warningOrange = 0xFFF59E0B;
  static const int lightGray = 0xFFF3F4F6;
  static const int darkGray = 0xFF1F2937;
  
  // Timing
  static const int defaultQuestionTimeLimit = 300; // 5 minutes in seconds
  static const int defaultHuntTimeLimit = 3600; // 1 hour in seconds
  static const int codingChallengeTimeLimit = 1800; // 30 minutes in seconds
  
  // Scoring
  static const int baseQuestionPoints = 10;
  static const int speedBonusMultiplier = 2;
  static const int maxSpeedBonusSeconds = 30;
  
  // QR Code
  static const double qrCodeSize = 200.0;
  static const int qrCodeExpiryHours = 24;
  
  // Location
  static const double defaultLocationRadius = 50.0; // meters
  static const double maxLocationRadius = 500.0; // meters
  
  // Coding Playground
  static const String playgroundBaseUrl = 'https://playground.scanseek.com';
  static const int teamCodeLength = 6;
  static const List<String> supportedLanguages = [
    'python',
    'java',
    'cpp',
    'javascript',
    'c'
  ];
  
  // API Endpoints
  static const String apiBaseUrl = 'https://api.scanseek.com';
  static const String codeExecutionEndpoint = '/execute';
  static const String testCaseValidationEndpoint = '/validate';
  
  // Storage Paths
  static const String userProfileImages = 'user_profiles';
  static const String questionImages = 'question_images';
  static const String submissionImages = 'submission_images';
  static const String eventBanners = 'event_banners';
  
  // Shared Preferences Keys
  static const String userRoleKey = 'user_role';
  static const String lastLoginKey = 'last_login';
  static const String themeKey = 'theme_mode';
  static const String languageKey = 'language';
  static const String notificationsKey = 'notifications_enabled';
}
