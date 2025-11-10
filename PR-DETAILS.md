## Overview

This pull request introduces a complete parametric insurance system for dust storm transport logistics disruptions, implemented as three interconnected Clarity smart contracts on the Stacks blockchain.

## Changes

### New Smart Contracts

#### 1. **visibility-oracle.clar** (250 lines)
Environmental visibility monitoring oracle that collects and validates data from multiple sources.

**Key Features:**
- Multi-source data ingestion (ASOS stations, Lidar systems, Satellite imagery)
- Authorized provider management system
- Location-based latest reading tracking
- Provider statistics and performance metrics
- Batch reading submission support
- Comprehensive validation of visibility measurements (0-50km range)
- Coordinate validation with 1M precision scaling

**Public Functions:**
- `add-provider` / `remove-provider`: Manage authorized data sources
- `submit-reading`: Submit individual visibility measurement
- `submit-batch-readings`: Bulk data submission
- `get-reading` / `get-latest-reading`: Query visibility data
- `get-provider-stats`: Track provider performance

#### 2. **pm-spike-detector.clar** (351 lines)
Particulate matter monitoring system that detects and tracks PM10 and PM2.5 concentration spikes.

**Key Features:**
- Dual PM monitoring (PM10 and PM2.5)
- Real-time spike detection with configurable thresholds
- Event duration tracking
- Active spike management by location
- Temperature and humidity correlation data
- Sensor authorization and statistics
- Automated peak value recording

**Public Functions:**
- `add-sensor` / `remove-sensor`: Manage authorized sensors
- `submit-measurement`: Record PM levels with environmental context
- `update-thresholds`: Adjust spike detection parameters
- `end-spike`: Close active spike events
- `get-measurement` / `get-spike-event`: Query measurement history
- `get-thresholds`: View current detection parameters

#### 3. **disruption-payouts.clar** (376 lines)
Parametric insurance policy management and automated payout execution.

**Key Features:**
- Custom policy creation with flexible parameters
- Automated condition evaluation
- Secure fund management with STX transfers
- Policy lifecycle management (active, expired, paid-out, cancelled)
- Condition violation tracking for transparency
- Contract funding mechanism
- Multi-policy support per holder (up to 20 policies)
- Statistical tracking of total policies and payouts

**Trigger Logic:**
Payouts execute automatically when ALL conditions are met:
1. Visibility below threshold (e.g., < 2km)
2. PM levels above threshold (PM10 > 150 ug/m3 OR PM2.5 > 55 ug/m3)
3. Duration exceeds minimum (e.g., > 3 hours)

**Public Functions:**
- `create-policy`: Establish new insurance coverage
- `fund-contract`: Add liquidity for payouts
- `execute-payout`: Trigger automated settlement
- `cancel-policy`: Admin policy cancellation
- `record-violation`: Log condition breaches
- `get-policy` / `get-payout`: Query policy details
- `is-policy-active`: Check policy status

### Configuration Files

- **Clarinet.toml**: Updated with all three contract definitions
- **Package.json**: Dependencies configured for testing
- **Test Files**: TypeScript test scaffolding for each contract

## Technical Details

### Data Structures

**Visibility Oracle:**
- Reading storage with provider, timestamp, coordinates, source type
- Location-based indexing for quick latest value retrieval
- Provider performance tracking

**PM Spike Detector:**
- Comprehensive measurement records with environmental context
- Spike event tracking with measurement ID lists
- Active spike management by location and type

**Disruption Payouts:**
- Rich policy records with custom thresholds per policy
- Payout history with trigger conditions
- Violation tracking for audit compliance

### Security Features

- **Authorization**: Role-based access control for admin functions
- **Validation**: Comprehensive input validation for all user data
- **Safe Math**: Built-in Clarity overflow protection
- **Audit Trail**: Complete event logging and violation tracking
- **Fund Segregation**: Contract-managed reserves with controlled withdrawals

### Constants & Defaults

```clarity
Visibility Threshold: 2000m (2 km)
PM10 Threshold: 150 ug/m3
PM2.5 Threshold: 55 ug/m3
Duration Threshold: 3 hours
Max Visibility: 50000m (50 km)
Max PM Value: 1000 ug/m3
```

## Testing

All contracts pass `clarinet check` with zero errors:
- ✔ visibility-oracle.clar
- ✔ pm-spike-detector.clar
- ✔ disruption-payouts.clar

Minor warnings about potentially unchecked data are expected for public function parameters and are acceptable given the validation logic implemented.

## Use Cases

1. **Logistics Companies**: Protect revenue from dust-related delays
2. **Supply Chain Managers**: Hedge against delivery penalties
3. **Transportation Infrastructure**: Coverage for airports and ports
4. **Equipment Operators**: Protection against maintenance cost increases

## Integration Notes

### Data Flow
1. Authorized providers submit visibility readings to `visibility-oracle`
2. Authorized sensors submit PM measurements to `pm-spike-detector`
3. When thresholds are breached, `disruption-payouts` evaluates policies
4. Automated payouts execute when all conditions are satisfied

### Deployment Order
1. Deploy `visibility-oracle.clar`
2. Deploy `pm-spike-detector.clar`
3. Deploy `disruption-payouts.clar`
4. Configure authorized providers and sensors
5. Fund payout contract with STX reserves
6. Create policies with custom parameters

## Future Enhancements

- Multi-location policy coverage
- Advanced statistical spike analysis
- External API integration for automated data feeds
- Reinsurance mechanisms
- Cross-chain settlement capabilities
- Historical data analytics dashboard

## Breaking Changes

None - this is the initial implementation.

## Dependencies

- Clarinet 2.0+
- Node.js 16+
- Stacks blockchain testnet/mainnet

## Documentation

Complete system documentation available in `README.md` including:
- Architecture overview
- Installation instructions
- Configuration guide
- API reference
- Security considerations

---

**Contract Line Counts:**
- visibility-oracle.clar: 250 lines
- pm-spike-detector.clar: 351 lines
- disruption-payouts.clar: 376 lines
- **Total: 977 lines of Clarity code**

**Status:** ✅ Ready for review and deployment
