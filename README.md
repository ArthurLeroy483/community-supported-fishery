# Community-Supported Fishery

A blockchain-based platform connecting sustainable fishing operations directly with local consumers through seasonal share programs. This system supports small-scale fishers while providing fresh, traceable seafood to communities.

## Overview

The Community-Supported Fishery platform leverages blockchain technology to create transparency and trust in the sustainable seafood supply chain. By connecting fishers directly with consumers, the platform ensures fair compensation for fishing communities while promoting responsible fishing practices and marine conservation.

## Key Features

### Catch Sharing & Distribution
- **Seasonal share programs** that allocate catch among community members
- **Flexible delivery scheduling** based on member preferences
- **Catch surplus handling** with local restaurant integration
- **Member credit systems** for fair distribution

### Sustainability & Traceability
- **Fishing vessel credentials** and registration
- **Catch reporting** with location and method tracking
- **Sustainability certifications** verification
- **Quota compliance** monitoring
- **Marine conservation impact** measurement

### Quality Assurance
- **Fish quality documentation** from boat to consumer
- **Storage condition monitoring** throughout the supply chain
- **Seasonal availability tracking** for optimal freshness
- **Fishing method verification** for sustainability standards

### Community Management
- **Member preferences** and dietary restrictions tracking
- **Allergen information** management
- **Preparation guidance** for different fish species
- **Subscription level** management

## Smart Contracts

### 1. Fishing Vessel and Catch Registry
Manages the complete lifecycle of fishing operations from vessel registration to catch reporting:

- Vessel credentials and certifications
- Real-time catch reporting and tracking
- Sustainability certification management
- Quota compliance verification
- Integration with marine conservation databases
- Fish quality and storage condition documentation
- Traceability from boat to consumer

### 2. Seafood Share Distribution
Handles the allocation and distribution of seasonal catch shares:

- Community member subscription management
- Catch share allocation algorithms
- Preference and dietary restriction tracking
- Flexible delivery scheduling
- Surplus handling and redistribution
- Member credit and payment systems
- Local restaurant overflow integration

## Benefits

### For Fishers
- **Direct market access** without intermediaries
- **Fair compensation** for sustainable practices
- **Simplified compliance** tracking
- **Market stability** through seasonal shares

### For Consumers
- **Fresh, traceable seafood** from local waters
- **Support for sustainable fishing** practices
- **Transparent supply chain** information
- **Connection to local fishing** communities

### For the Environment
- **Promoted sustainable fishing** methods
- **Quota compliance** enforcement
- **Marine conservation** impact tracking
- **Reduced food waste** through share programs

## Technology Stack

- **Blockchain**: Stacks blockchain using Clarity smart contracts
- **Smart Contracts**: Written in Clarity for security and predictability
- **Testing**: Clarinet development environment

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone https://github.com/ArthurLeroy483/community-supported-fishery.git

# Navigate to project directory
cd community-supported-fishery

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific contract tests
clarinet test
```

## Project Structure

```
community-supported-fishery/
├── contracts/
│   ├── fishing-vessel-and-catch-registry.clar
│   └── seafood-share-distribution.clar
├── tests/
│   ├── fishing-vessel-and-catch-registry.test.ts
│   └── seafood-share-distribution.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request. For major changes, please open an issue first to discuss what you would like to change.

## License

This project is open source and available under the MIT License.

## Contact

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

- Thanks to the sustainable fishing community for inspiration
- Built with Clarity on the Stacks blockchain
- Powered by Clarinet development tools
