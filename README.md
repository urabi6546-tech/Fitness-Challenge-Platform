# Fitness Challenge Platform

A decentralized fitness challenge platform built on the Stacks blockchain using Clarity smart contracts. Create group fitness challenges, compete on leaderboards, and automatically track activities through wearable device integration.

## Overview

Fitness Challenge Platform brings competitive fitness to the blockchain with features including:

- **Wearable Integration**: Seamless sync with Fitbit, Apple Health, and Strava
- **Custom Challenges**: Create personalized fitness challenges with flexible rules
- **Team Management**: Build teams and compete against other groups
- **Automated Scoring**: Real-time calculation and leaderboard updates
- **Push Notifications**: Stay engaged with challenge updates and achievements
- **Decentralized Records**: Immutable activity tracking on-chain

## Smart Contracts

### wearable-integrator

Handles wearable device data integration and activity verification:

- Connect multiple wearable devices per user (Fitbit, Apple Health, Strava)
- Record and verify fitness activities automatically
- Store activity data with timestamps and metrics
- Query user activity history and statistics
- Device authentication and authorization

### challenge-manager

Manages fitness challenges, teams, scoring, and notifications:

- Create custom fitness challenges with configurable parameters
- Team creation and member management
- Automated score calculation based on activities
- Real-time leaderboard rankings
- Achievement tracking and rewards
- Notification system for updates

## Features

- **Multi-Device Support**: Connect all your fitness trackers in one place
- **Flexible Challenges**: Distance, steps, calories, duration, or custom metrics
- **Social Competition**: Invite friends, create teams, climb leaderboards
- **Transparent Scoring**: All scores calculated and stored on-chain
- **Privacy First**: Users control which data to share
- **Achievement System**: Unlock badges and rewards for milestones

## Technology Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest
- **API Integration**: Fitbit, Apple Health, Strava APIs

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ for testing
- Stacks wallet for deployment
- Wearable device accounts (optional for testing)

### Installation

```bash
# Clone the repository
git clone https://github.com/urabi6546-tech/Fitness-Challenge-Platform.git

# Navigate to project directory
cd Fitness-Challenge-Platform

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Usage

#### Connecting a Wearable Device

```clarity
;; Register a new device
(contract-call? .wearable-integrator register-device
  "fitbit"
  "device-12345"
  "auth-token-xyz")
```

#### Recording an Activity

```clarity
;; Log a workout activity
(contract-call? .wearable-integrator log-activity
  "device-12345"
  "running"
  u10000  ;; steps
  u500    ;; calories
  u3600   ;; duration in seconds
  u5000)  ;; distance in meters
```

#### Creating a Challenge

```clarity
;; Create a 30-day step challenge
(contract-call? .challenge-manager create-challenge
  "30-Day Step Challenge"
  "daily-steps"
  u10000  ;; target: 10k steps/day
  u30)    ;; duration: 30 days
```

#### Joining a Team

```clarity
;; Join or create a team
(contract-call? .challenge-manager join-team
  u1      ;; challenge-id
  "Team Awesome")
```

## Contract Architecture

```
Fitness-Challenge-Platform/
├── contracts/
│   ├── wearable-integrator.clar    # Device integration & activity tracking
│   └── challenge-manager.clar      # Challenge & team management
├── tests/
│   ├── wearable-integrator.test.ts
│   └── challenge-manager.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
└── Clarinet.toml
```

## API Integration

### Supported Wearables

- **Fitbit**: Steps, heart rate, calories, sleep data
- **Apple Health**: All HealthKit metrics
- **Strava**: Running, cycling, swimming activities

### Data Flow

1. User authorizes device connection
2. Activity data synced via OAuth
3. Smart contract verifies and records data
4. Scores calculated and leaderboards updated
5. Notifications sent to participants

## Challenge Types

- **Step Challenges**: Daily or total step goals
- **Distance Challenges**: Running, cycling, swimming
- **Calorie Burn**: Energy expenditure competitions
- **Active Minutes**: Time-based challenges
- **Custom Metrics**: Define your own goals

## Security Considerations

- All device connections require OAuth authentication
- Activity data verified through cryptographic signatures
- User privacy controls for data sharing
- Challenge rules immutable once created
- Score calculation transparent and auditable

## Roadmap

- [ ] Support for additional wearable platforms
- [ ] Advanced analytics dashboard
- [ ] NFT achievement badges
- [ ] Token rewards for challenges
- [ ] Social features and messaging
- [ ] Integration with fitness brands

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License.

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Acknowledgments

- Built with [Clarinet](https://github.com/hirosystems/clarinet) by Hiro
- Powered by [Stacks blockchain](https://www.stacks.co/)
- Inspired by the fitness community
