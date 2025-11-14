
A blockchain-based system for renting secure cold storage units with pay-per-use pricing and automated verification.

## Overview

This smart contract enables decentralized cold storage unit management where users can rent verified storage spaces on a per-use basis. The system tracks availability, handles payments, manages rental periods, and maintains verification records for all storage units.

## Core Features

### Storage Unit Management
- Register new cold storage units with location and specifications
- Set pricing per hour/day for each unit
- Track capacity, dimensions, and security features
- Maintain active/inactive status

### Rental Operations
- Browse available storage units by location and size
- Reserve units for specific time periods
- Automatic payment calculation based on duration
- Deposit handling for security and damages

### Verification System
- Storage unit verification status tracking
- Maintenance history logging
- Access control records
- Temperature and condition monitoring logs

### Payment Processing
- Pay-per-use billing calculated by time
- Automatic refund for unused time
- Security deposit management
- Revenue tracking for unit owners

## Technical Architecture

### Data Structures
- Storage units mapped by unique IDs
- Rental agreements with timestamps
- Verification records with inspector details
- Payment history and deposit tracking

### Access Control
- Contract owner administrative functions
- Unit owner management capabilities
- Renter access permissions
- Verification authority roles

## Use Cases

1. **Personal Storage**: Rent secure climate-controlled space for valuables
2. **Business Archive**: Store physical documents and records securely
3. **Seasonal Storage**: Pay only for the months you need space
4. **Emergency Backup**: Quick access to verified secure locations

## Security Features

- Immutable rental agreements recorded on-chain
- Transparent pricing with no hidden fees
- Verification requirements before unit activation
- Automated deposit returns based on conditions

## Getting Started

### Prerequisites
- Clarinet CLI installed
- STX tokens for transactions
- Compatible Stacks wallet

### Deployment
```bash
clarinet check
clarinet test
clarinet deploy
```

## Contract Functions

### For Storage Owners
- `register-storage-unit`: Add new units to the network
- `update-unit-pricing`: Modify rental rates
- `mark-unit-available`: Change availability status
- `withdraw-earnings`: Collect rental payments

### For Renters
- `rent-storage-unit`: Reserve a unit for specific duration
- `extend-rental`: Add time to existing rental
- `end-rental-early`: Terminate rental and receive refund
- `get-rental-details`: View current rental information

### For Verifiers
- `verify-storage-unit`: Confirm unit meets standards
- `log-maintenance`: Record upkeep activities
- `report-condition`: Update storage unit status

### Public Queries
- `get-available-units`: List rentable storage spaces
- `get-unit-details`: View specifications and pricing
- `calculate-rental-cost`: Estimate price for duration
- `check-rental-status`: Verify active rentals

## Business Model

Storage owners earn revenue by:
- Setting competitive hourly/daily rates
- Maintaining verified and secure facilities
- Offering various sizes and security levels
- Building reputation through successful rentals

## Future Enhancements

- Multi-signature access for shared storage
- Insurance integration for stored items
- Reputation scoring for units and renters
- Geographic search and filtering
- Automated alerts for rental expiration

## License

MIT License - Open source for community development
