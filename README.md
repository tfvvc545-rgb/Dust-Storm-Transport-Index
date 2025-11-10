# Dust Storm Transport Index

## Overview

The Dust Storm Transport Index is a parametric smart contract system designed to provide coverage for dust event logistics disruptions. The system monitors environmental conditions including visibility and particulate matter (PM) concentrations to automatically trigger payouts when dust storm conditions exceed predefined thresholds.

## Problem Statement

Dust storms pose significant challenges to transportation and logistics operations, causing:
- Reduced visibility leading to transportation delays
- Equipment damage from particulate matter exposure
- Supply chain disruptions
- Economic losses for logistics providers

Traditional insurance models are slow to respond and require extensive claims processing. This parametric system provides automated, transparent coverage based on objective environmental metrics.

## System Architecture

### Smart Contracts

The system consists of three interconnected smart contracts:

#### 1. Visibility Oracle (`visibility-oracle.clar`)
Collects and validates visibility data from multiple sources:
- ASOS (Automated Surface Observing System) visibility measurements
- Lidar backscatter analysis for atmospheric particulate detection
- Satellite dust RGB composite imagery

**Key Functions:**
- Submit visibility readings with timestamp and location data
- Validate data sources and ensure data integrity
- Store historical visibility measurements
- Query current and historical visibility conditions

#### 2. PM Spike Detector (`pm-spike-detector.clar`)
Monitors particulate matter concentrations and identifies extreme events:
- PM10 (coarse particulate matter) monitoring
- PM2.5 (fine particulate matter) monitoring
- Transient spike detection algorithms
- Duration metric calculations

**Key Functions:**
- Record PM10 and PM2.5 measurements
- Detect concentration spikes above baseline thresholds
- Calculate event duration and severity
- Maintain spike event history

#### 3. Disruption Payouts (`disruption-payouts.clar`)
Manages parametric insurance policies and automated payouts:
- Policy creation and management
- Threshold configuration (visibility, PM levels, duration)
- Automated payout triggering
- Claims settlement and fund distribution

**Key Functions:**
- Create insurance policies with custom parameters
- Fund policy reserves
- Evaluate conditions against policy thresholds
- Execute automatic payouts when conditions are met
- Track payout history and policy status

## Parametric Trigger Logic

Payouts are automatically triggered when **all** of the following conditions are met:

1. **Visibility Threshold:** Visibility < X kilometers
2. **PM Threshold:** PM10 > Y μg/m³ OR PM2.5 > Y μg/m³
3. **Duration Threshold:** Conditions persist for Z consecutive hours

Example trigger configuration:
- Visibility < 2 km
- PM10 > 150 μg/m³
- Duration > 3 hours
- Payout: 10,000 STX

## Use Cases

### Logistics Companies
Protect against revenue loss from dust-related transportation delays and route disruptions.

### Supply Chain Managers
Hedge against delivery delays and contract penalties caused by environmental conditions.

### Transportation Infrastructure
Coverage for airports, ports, and highway systems affected by visibility and air quality.

### Equipment Operators
Protection against increased maintenance costs and equipment degradation from particulate exposure.

## Technical Specifications

### Data Sources
- **ASOS Stations:** Real-time visibility measurements from automated weather stations
- **Lidar Systems:** Backscatter data for atmospheric particulate detection
- **Satellite Imagery:** MODIS/VIIRS dust RGB composites for regional monitoring

### Measurement Standards
- Visibility: Measured in kilometers (km)
- PM10: Particulate matter ≤10 micrometers (μg/m³)
- PM2.5: Particulate matter ≤2.5 micrometers (μg/m³)
- Time Resolution: Hourly measurements
- Location: Latitude/longitude coordinates

### Smart Contract Language
- **Language:** Clarity (version 2.0+)
- **Blockchain:** Stacks
- **Settlement:** STX tokens

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/tfvvc545-rgb/Dust-Storm-Transport-Index.git

# Navigate to project directory
cd Dust-Storm-Transport-Index

# Install dependencies
npm install

# Run contract checks
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Check syntax
clarinet check

# Run tests
npm test
```

### Contract Deployment

```bash
# Deploy to testnet
clarinet integrate

# Deploy to mainnet (requires configuration)
clarinet deploy --mainnet
```

## Configuration

### Policy Parameters

Configure parametric triggers in `disruption-payouts.clar`:

```clarity
(define-data-var visibility-threshold uint u2000) ;; 2 km in meters
(define-data-var pm10-threshold uint u150) ;; μg/m³
(define-data-var pm25-threshold uint u55) ;; μg/m³
(define-data-var duration-threshold uint u3) ;; hours
```

### Data Source Configuration

Configure authorized data providers in `visibility-oracle.clar` and `pm-spike-detector.clar`.

## Testing

Comprehensive test suite covering:
- Contract initialization
- Data submission and validation
- Threshold evaluation logic
- Payout calculations
- Edge cases and error conditions

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check
```

## Security Considerations

- **Oracle Security:** Multi-source data validation to prevent single-point manipulation
- **Access Control:** Role-based permissions for contract administration
- **Fund Safety:** Segregated policy reserves with withdrawal restrictions
- **Audit Trail:** Complete event logging for all state changes

## Roadmap

### Phase 1 (Current)
- Core contract development
- Basic parametric logic
- Single-location monitoring

### Phase 2
- Multi-location coverage
- Advanced statistical analysis
- Integration with external APIs

### Phase 3
- Reinsurance mechanisms
- Cross-chain settlement
- Enhanced data sources

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

- **GitHub:** [@tfvvc545-rgb](https://github.com/tfvvc545-rgb)
- **Project Link:** [https://github.com/tfvvc545-rgb/Dust-Storm-Transport-Index](https://github.com/tfvvc545-rgb/Dust-Storm-Transport-Index)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- NOAA for ASOS data standards
- EPA for PM measurement protocols
- Clarity language documentation and community

---

**Disclaimer:** This system is designed for parametric coverage based on environmental data. Users should understand the terms and conditions of any policy created using these contracts.
