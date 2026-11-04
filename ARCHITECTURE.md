# Gym Management System - Project Architecture

## Overview
This project follows a clean architecture pattern with separation of concerns between the Flutter frontend (mobile, web, desktop) and the MongoDB API backend.

## Project Structure

```
proyecto_gimnasio/
├── backend/                          # MongoDB API (Node.js/Express)
│   ├── src/
│   │   ├── config/                   # Configuration files (database, environment)
│   │   ├── controllers/              # Request handlers
│   │   │   ├── auth/                 # Authentication controllers
│   │   │   ├── users/                # User management controllers
│   │   │   ├── clients/              # Client management controllers
│   │   │   ├── memberships/          # Membership controllers
│   │   │   ├── payments/             # Payment controllers
│   │   │   └── classes/              # Class management controllers
│   │   ├── models/                   # Data models (Mongoose schemas)
│   │   │   ├── user/
│   │   │   ├── client/
│   │   │   ├── membership/
│   │   │   ├── payment/
│   │   │   └── class/
│   │   ├── routes/                   # API route definitions
│   │   │   ├── auth/
│   │   │   ├── users/
│   │   │   ├── clients/
│   │   │   ├── memberships/
│   │   │   ├── payments/
│   │   │   └── classes/
│   │   ├── services/                 # Business logic
│   │   │   ├── auth/
│   │   │   ├── database/
│   │   │   └── email/
│   │   ├── middleware/               # Middleware functions
│   │   │   ├── auth/                 # Authentication middleware
│   │   │   ├── validation/          # Request validation
│   │   │   └── error/                # Error handling
│   │   └── utils/                    # Utility functions
│   ├── tests/                        # Backend tests
│   └── docs/                         # API documentation
│
├── lib/                              # Flutter application code
│   ├── core/                         # Core application features
│   │   ├── constants/                # App constants (API endpoints, strings)
│   │   ├── theme/                    # App themes and styling
│   │   ├── utils/                    # Utility functions
│   │   ├── routes/                   # Route definitions
│   │   ├── network/                  # Network client configuration
│   │   └── errors/                   # Error handling and exceptions
│   │
│   ├── features/                     # Feature-based modules (Clean Architecture)
│   │   ├── auth/                     # Authentication feature
│   │   │   ├── data/
│   │   │   │   ├── models/           # Data transfer objects (DTOs)
│   │   │   │   ├── repositories/     # Repository implementations
│   │   │   │   └── sources/          # Data sources (API, local storage)
│   │   │   ├── domain/
│   │   │   │   ├── entities/         # Business entities
│   │   │   │   ├── repositories/     # Repository interfaces
│   │   │   │   └── usecases/         # Business logic use cases
│   │   │   └── presentation/
│   │   │       ├── pages/            # Screen pages
│   │   │       ├── widgets/          # Reusable widgets
│   │   │       └── bloc/             # State management (BLoC/Cubit)
│   │   │
│   │   ├── clients/                  # Client management feature
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   ├── repositories/
│   │   │   │   └── sources/
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   ├── repositories/
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   │       ├── pages/
│   │   │       ├── widgets/
│   │   │       └── bloc/
│   │   │
│   │   ├── memberships/              # Membership management feature
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   ├── repositories/
│   │   │   │   └── sources/
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   ├── repositories/
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   │       ├── pages/
│   │   │       ├── widgets/
│   │   │       └── bloc/
│   │   │
│   │   ├── payments/                 # Payment management feature
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   ├── repositories/
│   │   │   │   └── sources/
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   ├── repositories/
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   │       ├── pages/
│   │   │       ├── widgets/
│   │   │       └── bloc/
│   │   │
│   │   ├── classes/                  # Class management feature
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   ├── repositories/
│   │   │   │   └── sources/
│   │   │   ├── domain/
│   │   │   │   ├── entities/
│   │   │   │   ├── repositories/
│   │   │   │   └── usecases/
│   │   │   └── presentation/
│   │   │       ├── pages/
│   │   │       ├── widgets/
│   │   │       └── bloc/
│   │   │
│   │   └── admin/                    # Admin dashboard feature
│   │       ├── data/
│   │       │   ├── models/
│   │       │   ├── repositories/
│   │       │   └── sources/
│   │       ├── domain/
│   │       │   ├── entities/
│   │       │   ├── repositories/
│   │       │   └── usecases/
│   │       └── presentation/
│   │           ├── pages/
│   │           ├── widgets/
│   │           └── bloc/
│   │
│   ├── shared/                       # Shared components across features
│   │   ├── widgets/                  # Reusable widgets
│   │   ├── components/               # UI components
│   │   └── providers/                # Global providers (state, theme)
│   │
│   └── main.dart                     # App entry point
│
├── assets/                           # Static assets
│   ├── images/                       # Image files
│   ├── icons/                        # Icon files
│   └── fonts/                        # Custom fonts
│
├── test/                             # Flutter tests
│   ├── unit/                         # Unit tests
│   ├── widget/                       # Widget tests
│   └── integration/                  # Integration tests
│
├── android/                          # Android platform configuration
├── ios/                              # iOS platform configuration
├── web/                              # Web platform configuration
├── linux/                            # Linux platform configuration
├── macos/                            # macOS platform configuration
└── windows/                          # Windows platform configuration
```

## Architecture Patterns

### Backend (MongoDB API)
- **Pattern**: MVC (Model-View-Controller)
- **Responsibilities**:
  - `controllers/`: Handle HTTP requests and responses
  - `models/`: Define MongoDB schemas and data models
  - `routes/`: Define API endpoints
  - `services/`: Implement business logic
  - `middleware/`: Handle authentication, validation, and errors
  - `config/`: Application configuration

### Frontend (Flutter)
- **Pattern**: Clean Architecture with BLoC state management
- **Layer Responsibilities**:
  - **Data Layer**: Handles data sources (API, local storage), models, and repository implementations
  - **Domain Layer**: Contains business entities, repository interfaces, and use cases (pure Dart, no Flutter dependencies)
  - **Presentation Layer**: UI components, pages, widgets, and state management (BLoC)

## User Stories Mapping

- **HU-01, HU-02, HU-03, HU-04**: Auth feature & Admin feature
- **HU-05, HU-06, HU-07**: Clients feature
- **HU-08, HU-09, HU-11**: Payments feature
- **HU-10**: Memberships feature
- **HU-12**: Classes feature

## Key Principles

1. **Single Responsibility**: Each folder/class has one clear purpose
2. **Dependency Inversion**: Domain layer doesn't depend on data layer
3. **Scalability**: Easy to add new features by following the same structure
4. **Testability**: Separation of concerns makes testing easier
5. **Platform Support**: Flutter supports mobile, web, and desktop from a single codebase
