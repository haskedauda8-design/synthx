[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Build Status](https://img.shields.io/badge/Build-Passing-brightgreen.svg)](#)

A decentralized platform built on the Stacks blockchain that incentivizes high-quality synthetic dataset generation through a tokenized reward system. SynthX enables researchers, data scientists, and AI developers to submit synthetic datasets for community validation and earn rewards based on quality assessments.

## 🌟 Overview

SynthX addresses the growing need for high-quality synthetic datasets in AI and machine learning by creating a decentralized marketplace where creators are rewarded for generating valuable synthetic data. The platform uses a peer-to-peer validation system with reputation-based incentives to ensure data quality.

## ✨ Key Features

### 📊 Dataset Submission & Validation
- **Decentralized Submission**: Submit synthetic datasets with required stake
- **Community Validation**: Registered validators assess dataset quality
- **Quality Scoring**: Datasets receive scores from 0-100 based on validator consensus
- **Time-bound Voting**: 24-hour validation periods for fair assessment

### 💰 Tokenized Rewards System  
- **Quality-based Rewards**: Higher quality scores earn better reward multipliers
- **Stake-backed Security**: Minimum 1 STX stake required for submissions
- **Automated Distribution**: Smart contract handles reward calculations and payouts
- **Reputation Tracking**: Build reputation through successful dataset contributions

### 👥 Validator Network
- **Open Registration**: Anyone can register as a dataset validator
- **Reputation System**: Track validation accuracy and build trust
- **Weighted Voting**: Future implementations will include reputation-based vote weighting
- **Incentive Alignment**: Validators earn through accurate assessments

### 🔒 Security & Transparency
- **Immutable Records**: All submissions and validations recorded on blockchain
- **Hash Verification**: Dataset integrity verified through cryptographic hashes
- **Transparent Governance**: Open-source smart contract logic
- **Anti-manipulation**: Multiple validation requirements prevent gaming

## 🏗️ System Architecture

### Smart Contract Structure

```
SynthX Contract (synthetic-data-rewards.clar)
├── Dataset Management
│   ├── submit-dataset()
│   ├── finalize-dataset()
│   └── get-dataset-info()
├── Validation System
│   ├── register-validator()
│   ├── vote-quality()
│   └── get-validator-info()
├── Rewards Engine
│   ├── claim-reward()
│   ├── calculate-final-reward()
│   └── get-dataset-reward()
└── Reputation System
    ├── update-user-reputation()
    ├── get-user-reputation()
    └── calculate-reputation-points()
```

### Data Models

#### Dataset Structure
```clarity
{
  creator: principal,
  title: string-ascii(100),
  description: string-ascii(500),
  data-hash: string-ascii(64),
  stake-amount: uint,
  creation-block: uint,
  voting-end-block: uint,
  total-votes: uint,
  quality-score: uint,
  reward-claimed: bool,
  approved: bool,
  active: bool
}
```

#### User Reputation
```clarity
{
  total-datasets-created: uint,
  successful-datasets: uint,
  total-rewards-earned: uint,
  validator-score: uint,
  reputation-points: uint
}
```

## 🚀 Getting Started

### Prerequisites
- [Clarinet CLI](https://github.com/hirosystems/clarinet) installed
- Node.js 16+ for testing
- Stacks wallet for mainnet interaction

### Installation

1. **Clone the repository**
   ```bash
   git clone https://github.com/your-org/synthx.git
   cd synthx
   ```

2. **Install dependencies**
   ```bash
   npm install
   ```

3. **Validate contracts**
   ```bash
   clarinet check
   ```

4. **Run tests**
   ```bash
   npm test
   ```

### Deployment

1. **Local Development**
   ```bash
   clarinet console
   ```

2. **Testnet Deployment**
   ```bash
   clarinet deploy --testnet
   ```

3. **Mainnet Deployment**
   ```bash
   clarinet deploy --mainnet
   ```

## 💻 Usage Guide

### For Dataset Creators

1. **Prepare Your Dataset**
   - Generate high-quality synthetic data
   - Create SHA-256 hash of your dataset
   - Prepare title and description (max 100/500 chars)

2. **Submit Dataset**
   ```clarity
   (contract-call? .synthetic-data-rewards submit-dataset 
     "ML Training Data - Customer Behavior" 
     "Synthetic dataset containing customer purchase patterns and behavioral metrics for ML model training. Generated using advanced GANs with privacy preservation."
     "a1b2c3d4e5f6789012345678901234567890abcdef1234567890abcdef123456")
   ```

3. **Monitor Validation**
   - Check voting progress during 24-hour period
   - View quality scores from validators
   - Track reputation building

4. **Claim Rewards**
   ```clarity
   (contract-call? .synthetic-data-rewards claim-reward u1)
   ```

### For Validators

1. **Register as Validator**
   ```clarity
   (contract-call? .synthetic-data-rewards register-validator)
   ```

2. **Evaluate Datasets**
   - Review dataset quality during voting period
   - Assess synthetic data fidelity and utility
   - Submit quality score (0-100)

3. **Submit Quality Vote**
   ```clarity
   (contract-call? .synthetic-data-rewards vote-quality u1 u85)
   ```

## 📈 Reward System

### Quality Score Multipliers

| Quality Score | Multiplier | Description |
|---------------|------------|-------------|
| 80-100        | 1.5x       | Exceptional quality datasets |
| 60-79         | 1.25x      | High quality datasets |
| 40-59         | 1.0x       | Acceptable quality datasets |
| 0-39          | 0.75x      | Low quality datasets |

### Reward Calculation

```
Base Reward = (Stake Amount × 10%) 
Final Reward = Base Reward × Quality Multiplier
```

Example:
- Stake: 1 STX (1,000,000 microSTX)
- Quality Score: 85
- Base Reward: 100,000 microSTX (0.1 STX)
- Final Reward: 150,000 microSTX (0.15 STX)

## 🛡️ Security Considerations

### Validation Requirements
- Minimum 3 validators per dataset
- 24-hour validation period
- 50% quality threshold for approval
- Hash verification for data integrity

### Economic Security
- 1 STX minimum stake requirement
- Reputation-based validator weighting
- Anti-sybil attack mechanisms
- Transparent reward calculations

### Smart Contract Security
- Comprehensive error handling
- Input validation on all functions
- Protection against reentrancy attacks
- Owner-only administrative functions

## 🔧 Configuration

### Platform Settings
- **Min Stake Amount**: 1,000,000 microSTX (1 STX)
- **Voting Period**: 144 blocks (~24 hours)
- **Min Validators**: 3 required for approval
- **Reward Pool**: 10% of stakes
- **Platform Fee**: 5% (adjustable by owner)

### Error Codes
- `u100`: Not authorized
- `u101`: Invalid dataset parameters
- `u103`: Dataset not found
- `u104`: Insufficient stake
- `u105`: Invalid quality score
- `u106`: Already voted
- `u108`: Reward already claimed

## 🧪 Testing

The project includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- --grep "Dataset Submission"

# Generate coverage report
npm run coverage
```

### Test Categories
- Contract deployment and initialization
- Dataset submission and validation
- Validator registration and voting
- Reward calculation and distribution
- Error handling and edge cases

## 📊 Platform Statistics

Track platform growth and engagement:

- Total datasets submitted
- Active validators count
- Total rewards distributed
- Average quality scores
- User reputation metrics

Query statistics:
```clarity
(contract-call? .synthetic-data-rewards get-platform-stats "total-datasets")
```

## 🤝 Contributing

We welcome contributions to SynthX! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Development Workflow
1. Fork the repository
2. Create feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit pull request

### Code Standards
- Follow Clarity best practices
- Include comprehensive tests
- Document all public functions
- Maintain backwards compatibility

## 📋 Roadmap

### Phase 1: Core Platform ✅
- [x] Basic dataset submission and validation
- [x] Validator registration system
- [x] Quality-based rewards
- [x] Reputation tracking

### Phase 2: Enhanced Features 🚧
- [ ] Reputation-weighted voting
- [ ] Dataset categories and tags
- [ ] Advanced reward mechanisms
- [ ] Governance token integration

### Phase 3: Ecosystem Growth 📅
- [ ] Mobile application
- [ ] Dataset marketplace
- [ ] Enterprise partnerships
- [ ] Cross-chain compatibility

## 🐛 Known Issues

- Validator vote weights currently equal (will be reputation-based in v2)
- Platform statistics require manual initialization
- Gas optimization opportunities in reward calculations

## 📜 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro team for Clarinet development tools
- Open-source AI community for dataset standards
- Early validators and dataset contributors

## 📞 Support

- **Documentation**: [docs.synthx.ai](https://docs.synthx.ai)
- **Discord**: [Join our community](https://discord.gg/synthx)
- **Issues**: [GitHub Issues](https://github.com/your-org/synthx/issues)
- **Email**: [support@synthx.ai](mailto:support@synthx.ai)

---

**Built with ❤️ for the decentralized AI future**

*SynthX - Where Quality Data Meets Blockchain Innovation* 🚀