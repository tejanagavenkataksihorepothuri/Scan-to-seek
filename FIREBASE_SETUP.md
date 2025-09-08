# Firebase Configuration Instructions

To set up Firebase for this project:

1. Go to https://firebase.google.com/
2. Create a new project or use an existing one
3. Add an Android app with package name: com.scanseek.scan_to_seek
4. Add an iOS app with bundle ID: com.scanseek.scanToSeek
5. Download the configuration files:
   - `google-services.json` for Android (place in android/app/)
   - `GoogleService-Info.plist` for iOS (place in ios/Runner/)
6. Enable the following Firebase services:
   - Authentication (Email/Password)
   - Cloud Firestore
   - Cloud Storage
   - Cloud Functions (optional for later)

## Security Rules

Apply the following Firestore security rules in your Firebase console:

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Allow authenticated users to read/write their own data
    match /users/{userId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Allow all authenticated users to read public collections
    match /treasure_hunts/{huntId} {
      allow read: if request.auth != null;
    }
    
    match /events/{eventId} {
      allow read: if request.auth != null;
    }
    
    match /leaderboards/{leaderboardId} {
      allow read: if request.auth != null;
    }
  }
}
```

## Initial Data

Create an initial admin user in Firestore:

Collection: users
Document ID: [admin-user-id]
Data:
```json
{
  "email": "admin@scanseek.com",
  "displayName": "System Admin",
  "role": "admin",
  "isActive": true,
  "createdAt": [current timestamp],
  "metadata": {
    "assignedEvents": [],
    "teamMembers": null,
    "profileImage": null,
    "preferences": {}
  }
}
```
