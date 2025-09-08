# Scan to Seek - Flutter Treasure Hunt App

A complete treasure hunt management system for hackathons with QR code scanning, role-based authentication, and coding playground integration.

## Features

### User Roles
- **Admin**: Manage coordinators, teams, and events
- **Coordinator**: Create treasure hunts, manage questions, monitor teams
- **Team**: Participate in hunts, scan QR codes, solve challenges

### Core Functionality
- 🔍 QR Code scanning for treasure hunt questions
- ⏱️ Real-time timers and scoring system
- 🏆 Live leaderboards with rankings
- 💻 Integrated coding playground for programming challenges
- 📱 Responsive mobile-first design
- 🔐 Firebase Authentication with role-based access

### Question Types
- Multiple Choice Questions (MCQ)
- True/False Questions
- Text Input Questions
- Image Upload Questions
- Coding Challenges
- Location-based Tasks

## Tech Stack
- **Frontend**: Flutter (Dart)
- **Backend**: Firebase (Auth, Firestore, Storage)
- **State Management**: BLoC Pattern
- **Navigation**: GoRouter
- **UI**: Material Design 3 with custom theming

## Getting Started

### Prerequisites
- Flutter SDK (3.9.2 or higher)
- Firebase account
- Android Studio / VS Code
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/your-username/scan-to-seek.git
cd scan-to-seek
```

2. Install dependencies:
```bash
flutter pub get
```

3. Set up Firebase:
   - Follow instructions in `FIREBASE_SETUP.md`
   - Add your `google-services.json` and `GoogleService-Info.plist` files

4. Run the app:
```bash
flutter run
```

## Project Structure

```
lib/
├── core/
│   ├── app.dart              # Main app widget
│   ├── router.dart           # Route configuration
│   ├── theme.dart            # App theming
│   └── constants.dart        # App constants
├── models/
│   ├── user_model.dart
│   ├── treasure_hunt.dart
│   ├── question.dart
│   ├── submission.dart
│   └── leaderboard.dart
├── services/
│   ├── auth_service.dart     # Authentication
│   └── firestore_service.dart # Database operations
├── presentation/
│   ├── blocs/               # State management
│   ├── pages/               # UI screens
│   └── widgets/             # Reusable components
└── utils/                   # Helper utilities
```

## Development Status

### Phase 1: Foundation ✅
- [x] Flutter project setup with folder structure
- [x] Firebase project configuration
- [x] Authentication service implementation
- [x] Basic routing with role-based guards
- [x] User models and database services

### Phase 2: Core Authentication 🚧
- [x] Login page with validation
- [x] Splash screen with auto-routing
- [ ] Profile management page (complete)
- [ ] Admin coordinator creation
- [ ] Role-based navigation

### Phase 3: Admin Features 📋
- [ ] Admin dashboard with statistics
- [ ] Coordinator management system
- [ ] Team creation and management
- [ ] Event creation and assignment
- [ ] Global analytics dashboard

### Phase 4: Coordinator Features 📋
- [ ] Coordinator dashboard
- [ ] Treasure hunt creation interface
- [ ] Question bank management
- [ ] QR code generation system
- [ ] Team monitoring dashboard

### Phase 5: Team Features 📋
- [ ] Team dashboard and hunt selection
- [ ] QR code scanner implementation
- [ ] Question interface for all types
- [ ] Results and feedback system
- [ ] Real-time leaderboards

### Phase 6: Coding Playground 📋
- [ ] Web playground development
- [ ] Team code generation system
- [ ] Code execution backend
- [ ] Test case validation
- [ ] Score integration with mobile app

## Contributing

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/amazing-feature`
3. Commit your changes: `git commit -m 'Add amazing feature'`
4. Push to the branch: `git push origin feature/amazing-feature`
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

For support, email support@scanseek.com or join our Slack channel.
