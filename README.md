
A blockchain-based solution for maintaining transparent and tamper-proof vehicle ownership records and registration histories on the Stacks blockchain.

## Overview

This smart contract provides a decentralized platform for recording, verifying, and tracking vehicle registrations throughout their lifecycle. Every registration event, ownership transfer, and status update becomes part of an immutable ledger that can be audited by authorized parties.

## Core Features

### Vehicle Registration Management
- Register new vehicles with comprehensive details (VIN, make, model, year, color)
- Store ownership information with timestamps
- Track complete registration history for each vehicle
- Maintain status indicators (active, suspended, expired, revoked)

### Ownership Transfer System
- Secure transfer of ownership between principals
- Automatic history logging for all transfers
- Timestamp-based audit trail
- Verification of current ownership before transfers

### Registration Status Control
- Update registration status based on compliance requirements
- Track expiration dates and renewal cycles
- Support for administrative actions (suspension, revocation)
- Query capabilities for current vehicle status

### Verification and Queries
- Retrieve complete vehicle information by VIN
- Access full registration history
- Verify current ownership
- Check registration validity status
- Count total registrations in system

## Data Structure

Each vehicle record contains:
- **VIN** (Vehicle Identification Number): Unique identifier
- **Make, Model, Year**: Vehicle specifications
- **Color**: Visual identification
- **Owner**: Current owner's principal address
- **Registration Date**: Initial registration timestamp
- **Expiration Date**: Current registration validity period
- **Status**: Active state of registration
- **Last Updated**: Most recent modification timestamp

## Function Reference

### Write Functions

- `register-vehicle`: Create new vehicle registration entry
- `transfer-ownership`: Change vehicle ownership with validation
- `update-registration-status`: Modify registration state
- `renew-registration`: Extend registration validity period
- `add-registration-event`: Log significant registration events

### Read-Only Functions

- `get-vehicle-info`: Retrieve complete vehicle record
- `get-owner`: Query current vehicle owner
- `get-registration-status`: Check current status
- `verify-ownership`: Confirm ownership for specific principal
- `get-registration-history`: Access complete event history
- `get-total-registrations`: Count system-wide registrations

## Error Codes

- `u100`: Vehicle already registered
- `u101`: Vehicle not found
- `u102`: Unauthorized access attempt
- `u103`: Invalid status transition
- `u104`: Expired registration
- `u105`: Transfer validation failed

## Usage Examples

### Registering a Vehicle
```clarity
(register-vehicle 
  "1HGCM82633A123456" 
  "Honda" 
  "Accord" 
  u2020 
  "Silver" 
  u1735689600)
```

### Transferring Ownership
```clarity
(transfer-ownership 
  "1HGCM82633A123456" 
  'ST2JHG321VVJZYQVKM28P3A8HZN5N2Y6NB42ABCD)
```

### Checking Registration Status
```clarity
(get-registration-status "1HGCM82633A123456")
```

## Security Considerations

- Only current owners can initiate transfers
- Administrative functions require contract owner privileges
- All state changes are permanently recorded
- Timestamp validation prevents backdated entries

## Development

Built with Clarinet for the Stacks blockchain. All contract logic is self-contained without external dependencies or cross-contract interactions.

### Requirements
- Clarinet CLI
- Stacks wallet for testing
- Node.js for test execution

### Testing
```bash
clarinet check
clarinet test
```

## License

This project is provided as-is for educational and production use.
