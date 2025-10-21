// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../contracts/RegistryAuthority.sol";
import "../contracts/CarbonCredit1155.sol";
import "../contracts/EvidenceAnchor.sol";
import "../contracts/utils/Types.sol";

/**
 * @title Configure
 * @dev Configuration script for the carbon credit system
 * @notice This script configures the deployed contracts with class URIs and optional pre-minting
 * @author Carbon Credit Token Suite
 */
contract Configure is Script {
    // Contract instances
    RegistryAuthority public registryAuthority;
    CarbonCredit1155 public carbonCredit;
    EvidenceAnchor public evidenceAnchor;

    // Configuration
    address public admin;
    address public adapter;

    function setUp() public {
        // Load contract addresses from deployment
        string memory network = vm.envOr("NETWORK", string("anvil"));
        string memory addressesFile = string(abi.encodePacked("out-addresses/", network, ".json"));
        
        // Read addresses from file
        string memory addressesJson = vm.readFile(addressesFile);
        
        // Parse addresses (simplified - in production, use proper JSON parsing)
        admin = vm.envOr("ADMIN_ADDRESS", address(0x1234567890123456789012345678901234567890));
        adapter = vm.envOr("ADAPTER_ADDRESS", address(0x2345678901234567890123456789012345678901));
        
        // Set contract addresses from environment or use defaults
        address registryAddress = vm.envOr("REGISTRY_AUTHORITY_ADDRESS", address(0));
        address carbonCreditAddress = vm.envOr("CARBON_CREDIT_ADDRESS", address(0));
        address evidenceAnchorAddress = vm.envOr("EVIDENCE_ANCHOR_ADDRESS", address(0));
        
        if (registryAddress != address(0)) {
            registryAuthority = RegistryAuthority(registryAddress);
        }
        if (carbonCreditAddress != address(0)) {
            carbonCredit = CarbonCredit1155(carbonCreditAddress);
        }
        if (evidenceAnchorAddress != address(0)) {
            evidenceAnchor = EvidenceAnchor(evidenceAnchorAddress);
        }
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Configuring contracts...");
        console.log("Deployer address:", deployer);
        console.log("Admin address:", admin);
        console.log("Adapter address:", adapter);

        vm.startBroadcast(deployerPrivateKey);

        // Configure class URIs
        _configureClassURIs();

        // Pre-mint demo credits if requested
        if (vm.envOr("PRE_MINT_DEMO", false)) {
            _preMintDemoCredits();
        }

        // Anchor demo evidence if requested
        if (vm.envOr("ANCHOR_DEMO_EVIDENCE", false)) {
            _anchorDemoEvidence();
        }

        vm.stopBroadcast();

        console.log("Configuration completed successfully!");
    }

    function _configureClassURIs() internal {
        console.log("Configuring class URIs...");
        
        // Class 1001: Solar Farm C - Vintage 2024
        string memory solarFarmURI = "https://api.carboncredits.com/metadata/1001.json";
        carbonCredit.setClassURI(1001, solarFarmURI);
        console.log("Set URI for class 1001:", solarFarmURI);

        // Class 1002: Wind Farm A - Vintage 2024
        string memory windFarmURI = "https://api.carboncredits.com/metadata/1002.json";
        carbonCredit.setClassURI(1002, windFarmURI);
        console.log("Set URI for class 1002:", windFarmURI);

        // Class 1003: Reforestation Project B - Vintage 2024
        string memory reforestationURI = "https://api.carboncredits.com/metadata/1003.json";
        carbonCredit.setClassURI(1003, reforestationURI);
        console.log("Set URI for class 1003:", reforestationURI);
    }

    function _preMintDemoCredits() internal {
        console.log("Pre-minting demo credits...");
        
        // Mint Solar Farm credits
        Types.IssuanceData memory solarData = Types.IssuanceData({
            projectIdHash: keccak256("SOLAR_FARM_C_2024"),
            vintageStart: 1704067200, // 2024-01-01
            vintageEnd: 1735689600,   // 2024-12-31
            factorRefHash: keccak256("RE-SOLAR"),
            issuanceEvidence: keccak256("SOLAR_EVIDENCE_BUNDLE_2024"),
            offchainRef: "https://registry.carboncredits.com/projects/SOLAR001"
        });
        
        carbonCredit.mint(1001, adapter, 10000, solarData);
        console.log("Minted 10,000 Solar Farm credits to adapter");

        // Mint Wind Farm credits
        Types.IssuanceData memory windData = Types.IssuanceData({
            projectIdHash: keccak256("WIND_FARM_A_2024"),
            vintageStart: 1704067200, // 2024-01-01
            vintageEnd: 1735689600,   // 2024-12-31
            factorRefHash: keccak256("RE-WIND"),
            issuanceEvidence: keccak256("WIND_EVIDENCE_BUNDLE_2024"),
            offchainRef: "https://registry.carboncredits.com/projects/WIND001"
        });
        
        carbonCredit.mint(1002, adapter, 5000, windData);
        console.log("Minted 5,000 Wind Farm credits to adapter");

        // Mint Reforestation credits
        Types.IssuanceData memory reforestationData = Types.IssuanceData({
            projectIdHash: keccak256("REFORESTATION_B_2024"),
            vintageStart: 1704067200, // 2024-01-01
            vintageEnd: 1735689600,   // 2024-12-31
            factorRefHash: keccak256("RE-FOREST"),
            issuanceEvidence: keccak256("FOREST_EVIDENCE_BUNDLE_2024"),
            offchainRef: "https://registry.carboncredits.com/projects/FOREST001"
        });
        
        carbonCredit.mint(1003, adapter, 7500, reforestationData);
        console.log("Minted 7,500 Reforestation credits to adapter");
    }

    function _anchorDemoEvidence() internal {
        console.log("Anchoring demo evidence...");
        
        // Anchor IoT monthly digest for Solar Farm
        bytes32 solarTopic = keccak256("IOT:SOLAR_FARM_C:2024-09");
        bytes32 solarHash = keccak256("SOLAR_IOT_DAILY_ROOT_2024_09");
        string memory solarURI = "https://ipfs.io/ipfs/QmSolarFarmIoTDigest202409";
        evidenceAnchor.anchor(solarTopic, solarHash, solarURI);
        console.log("Anchored Solar Farm IoT digest");

        // Anchor audit bundle for Wind Farm
        bytes32 windTopic = keccak256("AUDIT:WIND_FARM_A:2024-Q3");
        bytes32 windHash = keccak256("WIND_AUDIT_BUNDLE_2024_Q3");
        string memory windURI = "https://ipfs.io/ipfs/QmWindFarmAuditBundle2024Q3";
        evidenceAnchor.anchor(windTopic, windHash, windURI);
        console.log("Anchored Wind Farm audit bundle");

        // Anchor certificate hash for Reforestation
        bytes32 forestTopic = keccak256("CERT:REFORESTATION_B:2024");
        bytes32 forestHash = keccak256("FOREST_CERTIFICATE_2024");
        string memory forestURI = "https://ipfs.io/ipfs/QmForestCertificate2024";
        evidenceAnchor.anchor(forestTopic, forestHash, forestURI);
        console.log("Anchored Reforestation certificate");
    }
}
