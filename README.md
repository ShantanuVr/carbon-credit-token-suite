# Carbon Credit Token Suite

A production-quality, demo-appropriate smart contract suite powering carbon credit issuance, transfer, and retirement. The on-chain layer is minimal but authoritative: it tracks class supply, anchors evidence and issuance proofs, and emits rich events.

## Overview

This implementation provides a fungible class model (ERC-1155) where each `classId` represents a specific project/vintage (a "credit class"). It supports mint (issuance), transfer, and retire (burn) operations with strict role control via `RegistryAuthority`.

### Key Features

- **ERC-1155 Implementation**: Fungible tokens per class with efficient batch operations
- **Role-Based Access Control**: Strict permissions for issuance, retirement, and evidence anchoring
- **Evidence Anchoring**: Append-only anchoring of evidence hashes for auditability
- **Pausable Operations**: Emergency pause functionality across all contracts
- **Upgradeable Contracts**: UUPS proxy pattern for future improvements
- **Gas Optimized**: Efficient storage patterns and event-based data logging
- **Comprehensive Testing**: 95%+ test coverage with fuzz testing

## Architecture

### Core Contracts

1. **CarbonCredit1155**: Main ERC-1155 token contract for carbon credits
2. **RegistryAuthority**: Central authority for role management and system coordination
3. **EvidenceAnchor**: Contract for anchoring evidence hashes on-chain

### Role Model

- `DEFAULT_ADMIN_ROLE`: Grant/revoke roles, pause, authorize upgrades
- `ISSUER_ROLE`: Allowed to mint class supply
- `BURNER_ROLE`: Allowed to retire on behalf of holders (custodial path)
- `PAUSER_ROLE`: May pause/unpause the system
- `EVIDENCE_ROLE`: Allowed to anchor evidence/digests

### Data Structures

```solidity
struct IssuanceData {
    bytes32 projectIdHash;      // Hash of project identifier (no PII)
    uint64 vintageStart;        // Vintage period start
    uint64 vintageEnd;          // Vintage period end
    bytes32 factorRefHash;      // Emission factors reference
    bytes32 issuanceEvidence;   // Merkle root or CID hash
    string offchainRef;         // Optional URI reference
}

struct RetirementData {
    bytes32 purposeHash;        // Retirement purpose hash
    bytes32 beneficiaryHash;    // Beneficiary information hash
    bytes32 certificateHash;    // Optional certificate hash
    string offchainRef;         // Optional URI reference
}
```

## Quick Start

### Prerequisites

- [Foundry](https://book.getfoundry.sh/getting-started/installation)
- Node.js 16+
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd chain-core-contracts

# Install dependencies
forge install

# Install Node.js dependencies
npm install
```

### Development

```bash
# Compile contracts
forge build

# Run tests
forge test

# Run tests with coverage
forge coverage

# Run tests with gas reporting
forge test --gas-report

# Lint code
npm run lint

# Format code
npm run format
```

### Deployment

#### Local Development (Anvil)

```bash
# Start Anvil
anvil

# Deploy to Anvil
forge script script/Deploy.s.sol --rpc-url anvil --broadcast

# Configure contracts
forge script script/Configure.s.sol --rpc-url anvil --broadcast
```

#### Testnet Deployment

```bash
# Set environment variables
export PRIVATE_KEY="your-private-key"
export INFURA_API_KEY="your-infura-key"
export ETHERSCAN_API_KEY="your-etherscan-key"

# Deploy to Sepolia
forge script script/Deploy.s.sol --rpc-url sepolia --broadcast --verify

# Configure contracts
forge script script/Configure.s.sol --rpc-url sepolia --broadcast
```

## Usage Examples

### Minting Carbon Credits

```solidity
// Only accounts with ISSUER_ROLE can mint
IssuanceData memory data = IssuanceData({
    projectIdHash: keccak256("SOLAR_FARM_C_2024"),
    vintageStart: 1704067200, // 2024-01-01
    vintageEnd: 1735689600,   // 2024-12-31
    factorRefHash: keccak256("RE-SOLAR"),
    issuanceEvidence: keccak256("EVIDENCE_BUNDLE"),
    offchainRef: "https://registry.example.com/projects/SOLAR001"
});

carbonCredit.mint(1001, recipient, 10000, data);
```

### Retiring Carbon Credits

```solidity
// Only accounts with BURNER_ROLE can retire
RetirementData memory data = RetirementData({
    purposeHash: keccak256("CARBON_NEUTRALITY"),
    beneficiaryHash: keccak256("COMPANY_XYZ"),
    certificateHash: keccak256("CERTIFICATE_HASH"),
    offchainRef: "https://registry.example.com/retirements/123"
});

carbonCredit.retire(1001, holder, 100, data);
```

### Anchoring Evidence

```solidity
// Only accounts with EVIDENCE_ROLE can anchor
bytes32 topic = keccak256("IOT:SOLAR_FARM:2024-09");
bytes32 hash = keccak256("DAILY_IOT_DATA");
string memory uri = "https://ipfs.io/ipfs/QmEvidenceHash";

evidenceAnchor.anchor(topic, hash, uri);
```

### Querying Data

```solidity
// Get total issued and retired
uint256 totalIssued = carbonCredit.totalIssued(1001);
uint256 totalRetired = carbonCredit.totalRetired(1001);

// Get class information
ClassInfo memory info = carbonCredit.getClassInfo(1001);

// Get evidence anchors
uint256 anchorCount = evidenceAnchor.getAnchorCount(topic);
(bytes32 hash, string memory uri, uint256 blockTime) = evidenceAnchor.getLatestAnchor(topic);
```

## API Reference

### CarbonCredit1155

#### Functions

- `mint(uint256 classId, address to, uint256 amount, IssuanceData calldata data)`: Mint credits (ISSUER_ROLE)
- `retire(uint256 classId, address from, uint256 amount, RetirementData calldata data)`: Retire credits (BURNER_ROLE)
- `totalIssued(uint256 classId)`: Get total issued for a class
- `totalRetired(uint256 classId)`: Get total retired for a class
- `getClassInfo(uint256 classId)`: Get class information
- `setClassURI(uint256 classId, string calldata uri)`: Set class metadata URI (DEFAULT_ADMIN_ROLE)
- `pause()`: Pause the contract (PAUSER_ROLE)
- `unpause()`: Unpause the contract (PAUSER_ROLE)

#### Events

- `Issued(address indexed issuer, uint256 indexed classId, address indexed to, uint256 amount, IssuanceData data)`
- `Retired(address indexed operator, uint256 indexed classId, address indexed from, uint256 amount, RetirementData data)`
- `ClassURISet(uint256 indexed classId, string newUri)`

### RegistryAuthority

#### Functions

- `grantRoleBatch(bytes32 role, address[] calldata accounts)`: Grant roles to multiple accounts
- `revokeRoleBatch(bytes32 role, address[] calldata accounts)`: Revoke roles from multiple accounts
- `setPausers(address[] calldata pausers, bool enabled)`: Set multiple pausers
- `setIssuers(address[] calldata issuers, bool enabled)`: Set multiple issuers
- `setBurners(address[] calldata burners, bool enabled)`: Set multiple burners
- `setEvidenceRoles(address[] calldata accounts, bool enabled)`: Set multiple evidence roles
- `pauseAll()`: Pause all contracts (PAUSER_ROLE)
- `unpauseAll()`: Unpause all contracts (PAUSER_ROLE)

### EvidenceAnchor

#### Functions

- `anchor(bytes32 topic, bytes32 hash, string calldata uri)`: Anchor evidence (EVIDENCE_ROLE)
- `getAnchorCount(bytes32 topic)`: Get number of anchors for a topic
- `getAnchor(bytes32 topic, uint256 index)`: Get anchor by index
- `getLatestAnchor(bytes32 topic)`: Get latest anchor for a topic
- `getAllAnchors(bytes32 topic)`: Get all anchors for a topic
- `getAnchorsRange(bytes32 topic, uint256 startIndex, uint256 endIndex)`: Get anchors in range

#### Events

- `Anchored(bytes32 indexed topic, bytes32 indexed hash, string uri, uint256 indexed blockTime)`

## Security Considerations

### Access Control

- All critical functions are protected by role-based access control
- Roles are managed centrally through the RegistryAuthority
- Admin functions require DEFAULT_ADMIN_ROLE

### Data Privacy

- No personally identifiable information (PII) is stored on-chain
- Sensitive data is hashed before storage
- Off-chain references are used for detailed documentation

### Upgrade Safety

- UUPS proxy pattern for upgradeable contracts
- Storage layout compatibility checks
- Admin-controlled upgrade authorization

### Gas Optimization

- Events used for data logging instead of storage
- Efficient data structures (uint64 for timestamps)
- Batch operations for multiple accounts

## Testing

The test suite includes:

- **Unit Tests**: Individual function testing
- **Integration Tests**: Cross-contract interaction testing
- **Fuzz Tests**: Random input testing for robustness
- **Invariant Tests**: System-wide property verification
- **Gas Tests**: Gas consumption analysis

Run tests with:

```bash
# All tests
forge test

# Specific test file
forge test --match-contract CarbonCreditTest

# With gas reporting
forge test --gas-report

# With coverage
forge coverage
```

## Deployment Networks

### Supported Networks

- **Anvil**: Local development (Chain ID: 31337)
- **Sepolia**: Ethereum testnet (Chain ID: 11155111)
- **Amoy**: Polygon testnet (Chain ID: 80002)

### Configuration

Network-specific configuration is stored in `deploy/config.*.json` files:

```json
{
  "admin": "0x...",
  "adapter": "0x...",
  "baseURI": "https://api.example.com/metadata/{id}.json",
  "classes": [...],
  "demo": {
    "preMint": true,
    "anchorEvidence": true
  }
}
```

## Metadata Standards

Token metadata follows ERC-1155 standards with additional carbon credit attributes:

```json
{
  "name": "Solar Farm C — Vintage 2024",
  "description": "One carbon credit representing 1 tCO2e avoided.",
  "attributes": [
    {
      "trait_type": "projectIdHash",
      "value": "0x...",
      "display_type": "string"
    },
    {
      "trait_type": "vintageStart",
      "display_type": "date",
      "value": 1704067200
    },
    {
      "trait_type": "methodology",
      "value": "RE-SOLAR",
      "display_type": "string"
    }
  ]
}
```

## Monitoring and Analytics

### Events

All state changes emit events for off-chain monitoring:

- Issuance events for credit creation tracking
- Retirement events for credit consumption tracking
- Evidence anchoring events for audit trail
- Role management events for access control

### Metrics

Key metrics to monitor:

- Total issued vs. total retired per class
- Evidence anchoring frequency
- Role changes and access patterns
- Gas consumption trends

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

### Development Guidelines

- Follow Solidity style guide
- Write comprehensive tests
- Document all public functions
- Use meaningful variable names
- Add gas optimization comments

## License

MIT License - see LICENSE file for details.

## Support

For questions and support:

- Create an issue in the repository
- Check the documentation
- Review the test cases for usage examples

## Roadmap

### Phase 1 (Current)
- ✅ Core contract implementation
- ✅ Role-based access control
- ✅ Evidence anchoring
- ✅ Comprehensive testing

### Phase 2 (Future)
- 🔄 EIP-712 permit-style delegation
- 🔄 ERC-2771 meta-transactions
- 🔄 Subgraph for event indexing
- 🔄 Advanced analytics dashboard

### Phase 3 (Future)
- 🔄 Cross-chain bridge support
- 🔄 Automated compliance checking
- 🔄 Integration with carbon registries
- 🔄 Mobile SDK development