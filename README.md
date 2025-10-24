# UrbanFlow - Decentralized Urban Mobility Platform

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Clarity](https://img.shields.io/badge/clarity-smart%20contract-purple.svg)
![Stacks](https://img.shields.io/badge/stacks-blockchain-orange.svg)

## Overview

UrbanFlow is a comprehensive blockchain-based urban transportation platform built on the Stacks blockchain using Clarity smart contracts. It incentivizes sustainable transport choices, tracks commute patterns, enables carpooling, and helps optimize city mobility through decentralized data sharing and token rewards.

### Key Features

- **🚲 Multi-Modal Transport Tracking** - Support for various transport modes with eco-scoring
- **🪙 Token Rewards (UFT)** - Earn UrbanFlow Tokens for sustainable choices
- **🗺️ Route Registry** - Community-driven route sharing and discovery
- **🚗 Carpooling System** - Decentralized ride-sharing coordination
- **📊 Carbon Offset Tracking** - Monitor and reduce your carbon footprint
- **🚦 Real-time Traffic Reports** - Crowdsourced traffic information
- **⭐ Route Reviews** - Community ratings for safety and convenience
- **🏆 Reputation System** - Build credibility through consistent participation

## Token Economics

### UFT Token Details
- **Name:** UrbanFlow Mobility Token
- **Symbol:** UFT
- **Decimals:** 6
- **Max Supply:** 3,500,000 UFT

### Reward Structure

| Activity | Reward (UFT) | Description |
|----------|--------------|-------------|
| Eco Transport | 60 | Using transport with eco-score ≥ 7 |
| Route Sharing | 40 | Creating new routes |
| Traffic Report | 25 | Submitting traffic conditions |
| Carpooling | 90 | Completing carpooling trips |
| Peak Avoidance | 75 | 20%+ carbon reduction |
| Route Review | 20 | Writing detailed reviews |

## Core Components

### 1. Transport Modes

Transport modes are registered with environmental and performance metrics:

```clarity
{
  name: "Electric Bike",
  eco-score: 9,           // 1-10 scale
  carbon-factor: 5,       // grams CO2 per km
  cost-factor: 3,         // relative cost 1-10
  speed-factor: 6,        // relative speed 1-10
  verified: true
}
```

### 2. User Profiles

Each user has a comprehensive mobility profile:

- Username and location zones (home/work)
- Total trips and eco-friendly trip count
- Carbon savings and distance traveled
- Reputation score (starts at 100)
- Activity timestamps

### 3. Routes

Community-created routes with detailed information:

- Start/end locations
- Distance and estimated time
- Transport mode and difficulty level
- Usage statistics and ratings
- Active/inactive status

### 4. Trips

Individual trip records tracking:

- Route and transport mode used
- Start/end times and duration
- Carbon footprint calculation
- Passenger count (for carpooling)
- Verification status

### 5. Traffic Reports

Real-time crowdsourced traffic information:

- Location and report type (congestion, accident, construction, clear)
- Severity rating (1-5)
- Community voting
- Timestamp and verification

### 6. Carpooling Offers

Decentralized ride-sharing coordination:

- Route and departure time
- Available seats (max 4)
- Cost per seat
- Passenger list
- Status tracking (open, full, completed, cancelled)

## Public Functions

### Profile Management

```clarity
;; Update user information
(update-username (new-username (string-ascii 32)))
(update-zones (home-zone (string-ascii 32)) (work-zone (string-ascii 32)))
```

### Transport & Routes

```clarity
;; Add new transport mode
(add-transport-mode 
  (name (string-ascii 32))
  (eco-score uint)
  (carbon-factor uint)
  (cost-factor uint)
  (speed-factor uint))

;; Create a new route
(create-route
  (route-name (string-ascii 64))
  (start-location (string-ascii 64))
  (end-location (string-ascii 64))
  (distance-km uint)
  (estimated-time uint)
  (transport-mode-id uint)
  (difficulty-level uint))
```

### Trip Logging

```clarity
;; Log completed trip
(log-trip
  (route-id uint)
  (transport-mode-id uint)
  (actual-duration uint)
  (distance-km uint)
  (cost uint)
  (passengers uint))
```

### Community Features

```clarity
;; Report traffic conditions
(report-traffic
  (location (string-ascii 64))
  (report-type (string-ascii 32))
  (severity uint)
  (description (string-ascii 256)))

;; Review a route
(review-route
  (route-id uint)
  (rating uint)
  (review-text (string-ascii 500))
  (safety-rating uint)
  (convenience-rating uint))
```

### Carpooling

```clarity
;; Create carpool offer
(create-carpool-offer
  (route-id uint)
  (departure-time uint)
  (available-seats uint)
  (cost-per-seat uint))
```

### Carbon Tracking

```clarity
;; Update monthly carbon offset
(update-carbon-offset
  (baseline-emissions uint)
  (actual-emissions uint))
```

## Read-Only Functions

```clarity
(get-user-profile (user principal))
(get-transport-mode (mode-id uint))
(get-route (route-id uint))
(get-trip (trip-id uint))
(get-traffic-report (report-id uint))
(get-carpool-offer (offer-id uint))
(get-carbon-offset (user principal) (month uint))
(get-route-review (route-id uint) (reviewer principal))
(get-balance (user principal))
(get-total-supply)
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Unauthorized action |
| u104 | err-invalid-input | Invalid input parameters |
| u105 | err-insufficient-tokens | Insufficient token balance |
| u106 | err-route-unavailable | Route is inactive |
| u107 | err-invalid-coordinates | Invalid location coordinates |

## Installation & Testing

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- Stacks blockchain testnet access

### Setup

```bash
# Clone the repository
git clone https://github.com/your-org/urbanflow
cd urbanflow

# Check contract syntax
clarinet check

# Run tests
clarinet test

# Deploy to testnet
clarinet deploy --testnet
```

### Testing Example

```clarity
;; Initialize transport mode
(contract-call? .urbanflow add-transport-mode "Electric Bike" u9 u5 u3 u6)

;; Create a route
(contract-call? .urbanflow create-route 
  "Downtown Bike Path"
  "Main St & 1st Ave"
  "Market St & 5th Ave"
  u8
  u25
  u1
  u2)

;; Log a trip
(contract-call? .urbanflow log-trip u1 u1 u23 u8 u0 u0)

;; Check balance
(contract-call? .urbanflow get-balance tx-sender)
```

## Use Cases

### For Commuters
- Track and optimize daily commutes
- Earn rewards for eco-friendly choices
- Discover efficient routes shared by others
- Reduce carbon footprint with data-driven insights

### For Cities
- Gather anonymized mobility data
- Identify congestion patterns
- Promote sustainable transportation
- Improve infrastructure based on real usage

### For Environmental Organizations
- Incentivize carbon reduction
- Track community-wide sustainability metrics
- Reward green transportation adoption
- Build data for climate initiatives

### For Carpoolers
- Find ride-sharing opportunities
- Split costs transparently
- Build trust through reputation scores
- Coordinate schedules on-chain

## Security Considerations

- All token minting respects max supply cap
- User authorization checks on transfers
- Input validation on all public functions
- Reputation system prevents spam
- Route and report verification system

## Future Enhancements

- [ ] Integration with real-time GPS data
- [ ] NFT badges for sustainability milestones
- [ ] DAO governance for route verification
- [ ] Multi-city support with zone coordination
- [ ] Integration with public transit APIs
- [ ] Mobile app with wallet integration
- [ ] Advanced analytics dashboard
- [ ] Carbon credit marketplace

## Contributing

We welcome contributions! Please see [CONTRIBUTING.md](CONTRIBUTING.md) for details.

### Development Guidelines

1. Follow Clarity best practices
2. Add tests for new features
3. Update documentation
4. Submit PRs with clear descriptions

## License

This project is licensed under the MIT License - see [LICENSE](LICENSE) file for details.

## Contact

- Website: [urbanflow.io](https://urbanflow.io)
- Twitter: [@UrbanFlowWeb3](https://twitter.com/urbanflowweb3)
- Discord: [Join our community](https://discord.gg/urbanflow)
- Email: dev@urbanflow.io

## Acknowledgments

Built with ❤️ for sustainable urban mobility on the Stacks blockchain.

---

**Disclaimer:** This smart contract is provided as-is. Users should conduct their own security audits before deploying to mainnet.
