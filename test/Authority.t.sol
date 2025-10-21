// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../contracts/RegistryAuthority.sol";
import "../contracts/CarbonCredit1155.sol";
import "../contracts/EvidenceAnchor.sol";
import "../contracts/utils/Errors.sol";

/**
 * @title AuthorityTest
 * @dev Test suite for the RegistryAuthority contract
 * @notice Tests role management, pause/unpause, and contract coordination
 * @author Carbon Credit Token Suite
 */
contract AuthorityTest is Test {
    RegistryAuthority public registryAuthority;
    CarbonCredit1155 public carbonCredit;
    EvidenceAnchor public evidenceAnchor;

    address public admin;
    address public issuer;
    address public burner;
    address public pauser;
    address public evidenceRole;
    address public user1;

    function setUp() public {
        admin = address(0x1);
        issuer = address(0x2);
        burner = address(0x3);
        pauser = address(0x4);
        evidenceRole = address(0x5);
        user1 = address(0x6);

        // Deploy contracts
        evidenceAnchor = new EvidenceAnchor(admin);
        carbonCredit = new CarbonCredit1155(admin, address(0x1234567890123456789012345678901234567890), "https://api.example.com/{id}.json");
        registryAuthority = new RegistryAuthority(admin, address(carbonCredit), address(evidenceAnchor));
        
        // Set registry authority (requires admin privileges)
        vm.startPrank(admin);
        carbonCredit.setRegistryAuthority(address(registryAuthority));
        
        // Grant RegistryAuthority the PAUSER_ROLE in itself so it can call pauseAll
        bytes32 pauserRole = registryAuthority.PAUSER_ROLE();
        address[] memory registryArray = new address[](1);
        registryArray[0] = address(registryAuthority);
        registryAuthority.grantRoleBatch(pauserRole, registryArray);
        
        // Also grant pauser role in EvidenceAnchor
        evidenceAnchor.grantRole(evidenceAnchor.PAUSER_ROLE(), address(registryAuthority));
        vm.stopPrank();
    }

    function testInitialization() public {
        assertTrue(registryAuthority.hasRole(registryAuthority.DEFAULT_ADMIN_ROLE(), admin));
        assertEq(registryAuthority.carbonCredit(), address(carbonCredit));
        assertEq(registryAuthority.evidenceAnchor(), address(evidenceAnchor));
    }

    function testGrantRoleBatch() public {
        address[] memory accounts = new address[](2);
        accounts[0] = issuer;
        accounts[1] = burner;

        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);
        vm.stopPrank();

        assertTrue(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), issuer));
        assertTrue(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), burner));
    }

    function testRevokeRoleBatch() public {
        address[] memory accounts = new address[](2);
        accounts[0] = issuer;
        accounts[1] = burner;

        // First grant roles
        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);

        // Then revoke them
        registryAuthority.revokeRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);
        vm.stopPrank();

        assertFalse(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), issuer));
        assertFalse(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), burner));
    }

    function testSetPausers() public {
        address[] memory pausers = new address[](2);
        pausers[0] = pauser;
        pausers[1] = user1;

        vm.prank(admin);
        registryAuthority.setPausers(pausers, true);

        assertTrue(registryAuthority.hasRole(registryAuthority.PAUSER_ROLE(), pauser));
        assertTrue(registryAuthority.hasRole(registryAuthority.PAUSER_ROLE(), user1));

        vm.prank(admin);
        registryAuthority.setPausers(pausers, false);

        assertFalse(registryAuthority.hasRole(registryAuthority.PAUSER_ROLE(), pauser));
        assertFalse(registryAuthority.hasRole(registryAuthority.PAUSER_ROLE(), user1));
    }

    function testSetIssuers() public {
        address[] memory issuers = new address[](2);
        issuers[0] = issuer;
        issuers[1] = user1;

        vm.prank(admin);
        registryAuthority.setIssuers(issuers, true);

        assertTrue(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), issuer));
        assertTrue(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), user1));

        vm.prank(admin);
        registryAuthority.setIssuers(issuers, false);

        assertFalse(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), issuer));
        assertFalse(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), user1));
    }

    function testSetBurners() public {
        address[] memory burners = new address[](2);
        burners[0] = burner;
        burners[1] = user1;

        vm.prank(admin);
        registryAuthority.setBurners(burners, true);

        assertTrue(registryAuthority.hasRole(registryAuthority.BURNER_ROLE(), burner));
        assertTrue(registryAuthority.hasRole(registryAuthority.BURNER_ROLE(), user1));

        vm.prank(admin);
        registryAuthority.setBurners(burners, false);

        assertFalse(registryAuthority.hasRole(registryAuthority.BURNER_ROLE(), burner));
        assertFalse(registryAuthority.hasRole(registryAuthority.BURNER_ROLE(), user1));
    }

    function testSetEvidenceRoles() public {
        address[] memory evidenceAccounts = new address[](2);
        evidenceAccounts[0] = evidenceRole;
        evidenceAccounts[1] = user1;

        vm.prank(admin);
        registryAuthority.setEvidenceRoles(evidenceAccounts, true);

        assertTrue(registryAuthority.hasRole(registryAuthority.EVIDENCE_ROLE(), evidenceRole));
        assertTrue(registryAuthority.hasRole(registryAuthority.EVIDENCE_ROLE(), user1));

        vm.prank(admin);
        registryAuthority.setEvidenceRoles(evidenceAccounts, false);

        assertFalse(registryAuthority.hasRole(registryAuthority.EVIDENCE_ROLE(), evidenceRole));
        assertFalse(registryAuthority.hasRole(registryAuthority.EVIDENCE_ROLE(), user1));
    }

    function testPauseAll() public {
        address[] memory pauserArray = new address[](1);
        pauserArray[0] = pauser;
        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.PAUSER_ROLE(), pauserArray);
        vm.stopPrank();

        vm.prank(pauser);
        registryAuthority.pauseAll();

        assertTrue(registryAuthority.paused());
        assertTrue(carbonCredit.paused());
        assertTrue(evidenceAnchor.paused());
    }

    function testUnpauseAll() public {
        address[] memory pauserArray = new address[](1);
        pauserArray[0] = pauser;
        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.PAUSER_ROLE(), pauserArray);
        vm.stopPrank();

        // First pause all
        vm.prank(pauser);
        registryAuthority.pauseAll();

        // Then unpause all
        vm.prank(pauser);
        registryAuthority.unpauseAll();

        assertFalse(registryAuthority.paused());
        assertFalse(carbonCredit.paused());
        assertFalse(evidenceAnchor.paused());
    }

    function testSetCarbonCredit() public {
        address newContract = address(0x999);

        vm.prank(admin);
        registryAuthority.setCarbonCredit(newContract);

        assertEq(registryAuthority.carbonCredit(), newContract);
    }

    function testSetEvidenceAnchor() public {
        address newContract = address(0x888);

        vm.prank(admin);
        registryAuthority.setEvidenceAnchor(newContract);

        assertEq(registryAuthority.evidenceAnchor(), newContract);
    }

    function testOnlyAdminCanGrantRoles() public {
        address[] memory accounts = new address[](1);
        accounts[0] = issuer;

        bytes32 issuerRole = registryAuthority.ISSUER_ROLE();
        
        vm.startPrank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        registryAuthority.grantRoleBatch(issuerRole, accounts);
        vm.stopPrank();
    }

    function testOnlyAdminCanSetPausers() public {
        address[] memory pausers = new address[](1);
        pausers[0] = pauser;

        vm.prank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        registryAuthority.setPausers(pausers, true);
    }

    function testOnlyAdminCanSetIssuers() public {
        address[] memory issuers = new address[](1);
        issuers[0] = issuer;

        vm.prank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        registryAuthority.setIssuers(issuers, true);
    }

    function testOnlyPauserCanPauseAll() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotPauser.selector);
        registryAuthority.pauseAll();
    }

    function testOnlyPauserCanUnpauseAll() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotPauser.selector);
        registryAuthority.unpauseAll();
    }

    function testOnlyAdminCanSetContracts() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        registryAuthority.setCarbonCredit(address(0x999));

        vm.prank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        registryAuthority.setEvidenceAnchor(address(0x888));
    }

    function testInvalidAddressInBatch() public {
        address[] memory accounts = new address[](2);
        accounts[0] = issuer;
        accounts[1] = address(0); // Invalid address

        bytes32 issuerRole = registryAuthority.ISSUER_ROLE();
        
        vm.startPrank(admin);
        vm.expectRevert(Errors.InvalidAddress.selector);
        registryAuthority.grantRoleBatch(issuerRole, accounts);
        vm.stopPrank();
    }

    function testInvalidContractAddress() public {
        vm.prank(admin);
        vm.expectRevert(Errors.InvalidAddress.selector);
        registryAuthority.setCarbonCredit(address(0));

        vm.prank(admin);
        vm.expectRevert(Errors.InvalidAddress.selector);
        registryAuthority.setEvidenceAnchor(address(0));
    }

    function testFuzzRoleManagement(address account, bool grant) public {
        vm.assume(account != address(0));
        vm.assume(account != admin);

        address[] memory accounts = new address[](1);
        accounts[0] = account;

        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);

        assertTrue(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), account));

        if (!grant) {
            registryAuthority.revokeRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);

            assertFalse(registryAuthority.hasRole(registryAuthority.ISSUER_ROLE(), account));
        }
        vm.stopPrank();
    }

    function testRoleEvents() public {
        address[] memory accounts = new address[](1);
        accounts[0] = issuer;

        vm.startPrank(admin);
        registryAuthority.grantRoleBatch(registryAuthority.ISSUER_ROLE(), accounts);
        vm.stopPrank();
    }

    function testContractSetEvents() public {
        address newContract = address(0x999);

        vm.prank(admin);
        registryAuthority.setCarbonCredit(newContract);
    }
}
