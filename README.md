# MediChain

## Overview

MediChain is a decentralized pharmaceutical supply chain platform built on the Stacks blockchain using Clarity smart contracts. The system ensures medicine authenticity and prevents counterfeits in emerging markets by maintaining immutable records from manufacturer to patient.

## Problem Statement

Counterfeit medicines pose a significant threat to public health in emerging markets, with the World Health Organization estimating that 1 in 10 medical products in low- and middle-income countries is substandard or falsified. Traditional supply chain tracking systems are often centralized, vulnerable to tampering, and lack transparency.

## Solution

MediChain leverages blockchain technology to create an immutable, transparent, and decentralized pharmaceutical supply chain. By recording every step of the medicine journey on the blockchain, stakeholders can verify authenticity, track batch information, and ensure proper storage conditions throughout the supply chain.

## Architecture

The MediChain system consists of two core smart contracts:

### 1. Medicine Registry Contract
The medicine-registry contract maintains comprehensive records of pharmaceutical products throughout their lifecycle:
- **Manufacturer Registration**: Records pharmaceutical companies and their credentials
- **Product Registration**: Stores medicine details including name, batch number, manufacturing date, and expiration
- **Supply Chain Tracking**: Tracks medicine movement from manufacturer through distributors to pharmacies
- **Batch Management**: Associates individual medicine units with their manufacturing batches
- **Ownership Transfers**: Records custody changes as medicines move through the supply chain

### 2. Authenticity Verifier Contract
The authenticity-verifier contract validates medicine batches and ensures product integrity:
- **Counterfeit Detection**: Cross-references batch numbers against registered records to identify fake medicines
- **Storage Validation**: Verifies that medicines have been stored under proper conditions (temperature, humidity)
- **Expiration Checks**: Validates that medicines are within their expiration dates
- **Verification History**: Maintains audit trails of all verification attempts
- **Alert System**: Flags suspicious products for further investigation

## Key Features

- **Immutable Records**: Once recorded on the blockchain, medicine data cannot be altered or deleted
- **Transparency**: All stakeholders can verify medicine authenticity and supply chain history
- **Decentralization**: No single point of failure or control
- **Real-time Tracking**: Monitor medicine location and status throughout the supply chain
- **Consumer Protection**: End users can verify medicine authenticity before purchase
- **Regulatory Compliance**: Provides auditable records for regulatory authorities

## Use Cases

1. **Manufacturers**: Register new medicine batches and track distribution
2. **Distributors**: Verify authenticity when receiving products and record transfers
3. **Pharmacies**: Confirm medicine legitimacy before selling to consumers
4. **Patients**: Scan product codes to verify authenticity at point of purchase
5. **Regulators**: Access transparent supply chain data for oversight and enforcement

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/miracleedo92-stack/MediChain.git

# Navigate to project directory
cd MediChain

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/medicine-registry_test.ts
```

## Smart Contract Details

### Medicine Registry
- Stores medicine information with unique identifiers
- Manages supply chain participant roles and permissions
- Tracks custody transfers with timestamps
- Links individual products to manufacturing batches

### Authenticity Verifier
- Validates batch authenticity against registry records
- Checks storage condition compliance
- Monitors expiration dates
- Generates verification certificates
- Maintains verification audit logs

## Security Considerations

- All functions include proper authorization checks
- Only registered manufacturers can create medicine records
- Ownership transfers require verification from both parties
- Storage condition data is validated before recording
- Immutable records prevent post-facto tampering

## Future Enhancements

- Integration with IoT sensors for automated storage monitoring
- Mobile app for consumer verification
- Multi-signature requirements for critical operations
- Integration with existing ERP systems
- Support for recall management
- Analytics dashboard for supply chain insights

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions or support, please open an issue on the GitHub repository.

---

**Co-Authored-By: Warp <agent@warp.dev>**
