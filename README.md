# Route Optimization Rewards Smart Contract

A Clarity smart contract that incentivizes efficient route optimization for delivery drivers and logistics providers on the Stacks blockchain.

## 📋 Overview

This contract rewards users based on their route optimization performance, calculating efficiency scores and distributing rewards from a communal pool. It tracks user statistics, manages reputation scores, and provides comprehensive route management features.

## 🎯 Key Features

### Route Management
- **Register Routes**: Drivers register planned routes with start/end points, distance, and estimated completion time
- **Complete Routes**: Submit actual completion time to calculate efficiency scores
- **Claim Rewards**: Eligible drivers claim earned rewards based on performance

### Reward System
- **Dynamic Calculation**: Rewards based on efficiency score and distance traveled
- **Minimum Threshold**: Default 70% efficiency required for rewards (configurable)
- **Performance Bonuses**: Higher efficiency = higher rewards

### User Tracking
- **Statistics**: Total routes, total rewards, average efficiency
- **Reputation System**: Earn reputation points (10 for 90%+ efficiency, 5 otherwise)
- **Historical Data**: Persistent performance tracking

### Security Features
- **Input Validation**: All inputs thoroughly validated with bounds checking
- **Access Control**: Owner-only administrative functions
- **Fraud Prevention**: Duplicate route prevention, ownership verification
- **Emergency Controls**: Contract pause mechanism

## 📊 Contract Parameters

| Parameter | Default | Range | Description |
|-----------|---------|-------|-------------|
| Min Efficiency | 70% | 0-100% | Minimum efficiency for rewards |
| Base Reward | 100 | >0 | Base reward amount |
| Max Route ID | 1,000,000 | - | Maximum route identifier |
| Max Distance | 10,000 | - | Maximum route distance |
| Max Time | 86,400 | - | Maximum time (24 hours) |

## 🔧 Usage

### For Drivers

#### 1. Register a Route
```clarity
(contract-call? .route-rewards register-route 
  u1                    ;; route-id
  "NYC Warehouse"       ;; start-point
  "Brooklyn Depot"      ;; end-point
  u150                  ;; distance (km)
  u7200)                ;; estimated-time (seconds)
```

#### 2. Complete a Route
```clarity
(contract-call? .route-rewards complete-route 
  u1                    ;; route-id
  u6500)                ;; actual-time (seconds)
```

#### 3. Claim Your Reward
```clarity
(contract-call? .route-rewards claim-reward u1)
```

### For Administrators

#### Add Funds to Reward Pool
```clarity
(contract-call? .route-rewards add-funds u10000)
```

#### Adjust Parameters
```clarity
;; Set minimum efficiency threshold
(contract-call? .route-rewards set-min-efficiency u75)

;; Update base reward amount
(contract-call? .route-rewards set-base-reward u150)
```

#### Manage Verifiers
```clarity
;; Add a verifier
(contract-call? .route-rewards add-verifier 'SP2...)

;; Remove a verifier
(contract-call? .route-rewards remove-verifier 'SP2...)
```

#### Emergency Control
```clarity
;; Pause/unpause contract
(contract-call? .route-rewards toggle-contract-pause)
```

## 📖 Read-Only Functions

### Get Route Details
```clarity
(contract-call? .route-rewards get-route u1)
```

### Check User Statistics
```clarity
(contract-call? .route-rewards get-user-stats tx-sender)
```

### View Contract Stats
```clarity
(contract-call? .route-rewards get-contract-stats)
```

### Check Reputation Score
```clarity
(contract-call? .route-rewards get-user-reputation tx-sender)
```

### Get Current Settings
```clarity
(contract-call? .route-rewards get-reward-pool)
(contract-call? .route-rewards get-min-efficiency)
(contract-call? .route-rewards get-base-reward)
```

## 🧮 Efficiency Calculation

**Efficiency Score** = (Estimated Time ÷ Actual Time) × 100

- **100%**: Completed on time or faster
- **90%+**: Excellent performance (bonus reputation points)
- **70-89%**: Good performance (standard reputation)
- **<70%**: Below threshold (no reward)

## 💰 Reward Calculation

```
Base Reward = 100
Efficiency Multiplier = Efficiency ÷ 50
Distance Bonus = Distance ÷ 10

Total Reward = Base + (Efficiency Multiplier × Distance Bonus)
```

**Example**: 
- Efficiency: 95%
- Distance: 150 km
- Reward: 100 + (1.9 × 15) = 128.5 tokens

## 🚨 Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR_UNAUTHORIZED | Caller lacks permission |
| u101 | ERR_NOT_FOUND | Route doesn't exist |
| u102 | ERR_ALREADY_EXISTS | Route already registered/completed |
| u103 | ERR_INVALID_PARAMS | Invalid input parameters |
| u104 | ERR_INSUFFICIENT_BALANCE | Reward pool too low |
| u105 | ERR_ROUTE_NOT_COMPLETED | Route not yet completed |
| u106 | ERR_ALREADY_CLAIMED | Reward already claimed |
| u107 | ERR_ROUTE_EXPIRED | Route has expired |

## 🛡️ Security Considerations

1. **Input Validation**: All inputs validated before processing
2. **Access Control**: Critical functions restricted to contract owner
3. **Reentrancy Protection**: State updates before external calls
4. **Integer Overflow**: Using safe arithmetic operations
5. **Principal Validation**: Verifier principals checked with `is-standard`

## 📈 Use Cases

- **Delivery Services**: Reward drivers for timely, efficient deliveries
- **Logistics Companies**: Optimize fleet performance with incentives
- **Courier Networks**: Gamify route optimization
- **Supply Chain**: Track and reward efficient transportation

## 🔮 Future Enhancements

- Multi-token reward support
- Time-weighted reputation decay
- Route difficulty multipliers
- Team-based competitions
- NFT badges for achievements
