// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "forge-std/console.sol";
import "../contracts/RegistryAuthority.sol";
import "../contracts/CarbonCredit1155.sol";
import "../contracts/EvidenceAnchor.sol";

/**
 * @title Deploy
 * @dev Deployment script for the carbon credit system
 * @notice This script deploys all contracts and sets up the initial configuration
 * @author Carbon Credit Token Suite
 */
contract Deploy is Script {
    // Contract instances
    RegistryAuthority public registryAuthority;
    CarbonCredit1155 public carbonCredit;
    EvidenceAnchor public evidenceAnchor;

    // Configuration
    address public admin;
    address public adapter;
    string public baseURI;

    function setUp() public {
        // Load configuration from environment or use defaults
        admin = vm.envOr("ADMIN_ADDRESS", address(0x1234567890123456789012345678901234567890));
        adapter = vm.envOr("ADAPTER_ADDRESS", address(0x2345678901234567890123456789012345678901));
        baseURI = vm.envOr("BASE_URI", string("https://api.carboncredits.com/metadata/{id}.json"));
    }

    function run() public {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        console.log("Deploying contracts...");
        console.log("Deployer address:", deployer);
        console.log("Admin address:", admin);
        console.log("Adapter address:", adapter);
        console.log("Base URI:", baseURI);

        vm.startBroadcast(deployerPrivateKey);

        // Deploy EvidenceAnchor
        console.log("Deploying EvidenceAnchor...");
        evidenceAnchor = new EvidenceAnchor(admin);
        console.log("EvidenceAnchor deployed at:", address(evidenceAnchor));

        // Deploy CarbonCredit1155
        console.log("Deploying CarbonCredit1155...");
        carbonCredit = new CarbonCredit1155(admin, address(0), baseURI);
        console.log("CarbonCredit1155 deployed at:", address(carbonCredit));

        // Deploy RegistryAuthority with contract addresses
        console.log("Deploying RegistryAuthority...");
        registryAuthority = new RegistryAuthority(admin, address(carbonCredit), address(evidenceAnchor));
        console.log("RegistryAuthority deployed at:", address(registryAuthority));

        // Set registry authority in carbon credit contract
        console.log("Setting registry authority...");
        carbonCredit.setRegistryAuthority(address(registryAuthority));

        // Grant RegistryAuthority the PAUSER_ROLE so it can pause other contracts
        console.log("Granting RegistryAuthority pause permissions...");
        bytes32 pauserRole = registryAuthority.PAUSER_ROLE();
        address[] memory registryArray = new address[](1);
        registryArray[0] = address(registryAuthority);
        registryAuthority.grantRoleBatch(pauserRole, registryArray);
        evidenceAnchor.grantRole(evidenceAnchor.PAUSER_ROLE(), address(registryAuthority));

        // Grant roles to adapter
        console.log("Granting roles to adapter...");
        address[] memory adapterArray = new address[](1);
        adapterArray[0] = adapter;
        registryAuthority.setIssuers(adapterArray, true);
        registryAuthority.setBurners(adapterArray, true);
        registryAuthority.setEvidenceRoles(adapterArray, true);

        // Grant admin roles
        console.log("Granting admin roles...");
        address[] memory adminArray = new address[](1);
        adminArray[0] = admin;
        registryAuthority.grantRoleBatch(registryAuthority.DEFAULT_ADMIN_ROLE(), adminArray);
        registryAuthority.grantRoleBatch(pauserRole, adminArray);

        vm.stopBroadcast();

        // Save deployment addresses
        _saveAddresses();

        // Print summary
        _printSummary();
    }

    function _saveAddresses() internal {
        string memory network = vm.envOr("NETWORK", string("anvil"));
        string memory filename = string(abi.encodePacked("out-addresses/", network, ".json"));
        
        string memory json = string(abi.encodePacked(
            '{\n',
            '  "network": "', network, '",\n',
            '  "deploymentTime": ', vm.toString(block.timestamp), ',\n',
            '  "admin": "', vm.toString(admin), '",\n',
            '  "adapter": "', vm.toString(adapter), '",\n',
            '  "baseURI": "', baseURI, '",\n',
            '  "contracts": {\n',
            '    "RegistryAuthority": "', vm.toString(address(registryAuthority)), '",\n',
            '    "CarbonCredit1155": "', vm.toString(address(carbonCredit)), '",\n',
            '    "EvidenceAnchor": "', vm.toString(address(evidenceAnchor)), '"\n',
            '  }\n',
            '}'
        ));

        vm.writeFile(filename, json);
        console.log("Addresses saved to:", filename);
    }

    function _printSummary() internal view {
        console.log("\n=== DEPLOYMENT SUMMARY ===");
        console.log("Network:", vm.envOr("NETWORK", string("anvil")));
        console.log("Admin:", admin);
        console.log("Adapter:", adapter);
        console.log("Base URI:", baseURI);
        console.log("\nContract Addresses:");
        console.log("RegistryAuthority:", address(registryAuthority));
        console.log("CarbonCredit1155:", address(carbonCredit));
        console.log("EvidenceAnchor:", address(evidenceAnchor));
        console.log("\nRoles Granted:");
        console.log("- Admin: DEFAULT_ADMIN_ROLE, PAUSER_ROLE");
        console.log("- Adapter: ISSUER_ROLE, BURNER_ROLE, EVIDENCE_ROLE");
        console.log("========================\n");
    }
}
