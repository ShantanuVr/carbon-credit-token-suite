// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../contracts/CarbonCredit1155.sol";
import "../contracts/RegistryAuthority.sol";
import "../contracts/EvidenceAnchor.sol";
import "../contracts/utils/Types.sol";
import "../contracts/utils/Errors.sol";

/**
 * @title CarbonCreditTest
 * @dev Comprehensive test suite for the CarbonCredit1155 contract
 * @notice Tests mint, retire, transfer, pause, and role management functionality
 * @author Carbon Credit Token Suite
 */
contract CarbonCreditTest is Test {
    CarbonCredit1155 public carbonCredit;
    RegistryAuthority public registryAuthority;
    EvidenceAnchor public evidenceAnchor;

    address public admin;
    address public issuer;
    address public burner;
    address public pauser;
    address public user1;
    address public user2;

    uint256 public constant CLASS_ID = 1001;
    uint256 public constant MINT_AMOUNT = 1000;
    uint256 public constant RETIRE_AMOUNT = 100;

    Types.IssuanceData public issuanceData;
    Types.RetirementData public retirementData;

    event Issued(
        address indexed issuer,
        uint256 indexed classId,
        address indexed to,
        uint256 amount,
        Types.IssuanceData data
    );

    event Retired(
        address indexed operator,
        uint256 indexed classId,
        address indexed from,
        uint256 amount,
        Types.RetirementData data
    );

    function setUp() public {
        admin = address(0x1);
        issuer = address(0x2);
        burner = address(0x3);
        pauser = address(0x4);
        user1 = address(0x5);
        user2 = address(0x6);

        // Deploy contracts
        evidenceAnchor = new EvidenceAnchor(admin);
        carbonCredit = new CarbonCredit1155(admin, address(0x1234567890123456789012345678901234567890), "https://api.example.com/{id}.json");
        registryAuthority = new RegistryAuthority(admin, address(carbonCredit), address(evidenceAnchor));
        
        // Set registry authority (requires admin privileges)
        vm.startPrank(admin);
        carbonCredit.setRegistryAuthority(address(registryAuthority));
        
        // Grant RegistryAuthority the PAUSER_ROLE so it can pause other contracts
        bytes32 pauserRole = registryAuthority.PAUSER_ROLE();
        address[] memory registryArray = new address[](1);
        registryArray[0] = address(registryAuthority);
        registryAuthority.grantRoleBatch(pauserRole, registryArray);
        evidenceAnchor.grantRole(evidenceAnchor.PAUSER_ROLE(), address(registryAuthority));
        vm.stopPrank();

        // Grant roles
        vm.startPrank(admin);
        address[] memory issuerArray = new address[](1);
        issuerArray[0] = issuer;
        registryAuthority.grantRoleBatch(registryAuthority.ISSUER_ROLE(), issuerArray);
        
        address[] memory burnerArray = new address[](1);
        burnerArray[0] = burner;
        registryAuthority.grantRoleBatch(registryAuthority.BURNER_ROLE(), burnerArray);
        
        address[] memory pauserArray = new address[](1);
        pauserArray[0] = pauser;
        registryAuthority.grantRoleBatch(registryAuthority.PAUSER_ROLE(), pauserArray);
        vm.stopPrank();

        // Set up test data
        issuanceData = Types.IssuanceData({
            projectIdHash: keccak256("TEST_PROJECT"),
            vintageStart: 1704067200, // 2024-01-01
            vintageEnd: 1735689600,   // 2024-12-31
            factorRefHash: keccak256("TEST_METHODOLOGY"),
            issuanceEvidence: keccak256("TEST_EVIDENCE"),
            offchainRef: "https://test.example.com/project"
        });

        retirementData = Types.RetirementData({
            purposeHash: keccak256("TEST_PURPOSE"),
            beneficiaryHash: keccak256("TEST_BENEFICIARY"),
            certificateHash: keccak256("TEST_CERTIFICATE"),
            offchainRef: "https://test.example.com/retirement"
        });
    }

    function testMint() public {
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        assertEq(carbonCredit.balanceOf(user1, CLASS_ID), MINT_AMOUNT);
        assertEq(carbonCredit.totalIssued(CLASS_ID), MINT_AMOUNT);
        assertEq(carbonCredit.totalRetired(CLASS_ID), 0);
    }

    function testMintSetsClassInfo() public {
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        Types.ClassInfo memory classInfo = carbonCredit.getClassInfo(CLASS_ID);
        assertEq(classInfo.projectIdHash, issuanceData.projectIdHash);
        assertEq(classInfo.vintageStart, issuanceData.vintageStart);
        assertEq(classInfo.vintageEnd, issuanceData.vintageEnd);
    }

    function testMintEmitsEvent() public {
        vm.expectEmit(true, true, true, true);
        emit Issued(issuer, CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);
    }

    function testRetire() public {
        // First mint some credits
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        // Then retire some
        vm.prank(burner);
        carbonCredit.retire(CLASS_ID, user1, RETIRE_AMOUNT, retirementData);

        assertEq(carbonCredit.balanceOf(user1, CLASS_ID), MINT_AMOUNT - RETIRE_AMOUNT);
        assertEq(carbonCredit.totalIssued(CLASS_ID), MINT_AMOUNT);
        assertEq(carbonCredit.totalRetired(CLASS_ID), RETIRE_AMOUNT);
    }

    function testRetireEmitsEvent() public {
        // First mint some credits
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        vm.expectEmit(true, true, true, true);
        emit Retired(burner, CLASS_ID, user1, RETIRE_AMOUNT, retirementData);

        vm.prank(burner);
        carbonCredit.retire(CLASS_ID, user1, RETIRE_AMOUNT, retirementData);
    }

    function testRetireUnderflow() public {
        // First mint some credits
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        // Try to retire more than available
        vm.prank(burner);
        vm.expectRevert(Errors.UnderflowRetire.selector);
        carbonCredit.retire(CLASS_ID, user1, MINT_AMOUNT + 1, retirementData);
    }

    function testTransfer() public {
        // First mint some credits
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        // Transfer to user2
        vm.prank(user1);
        carbonCredit.safeTransferFrom(user1, user2, CLASS_ID, RETIRE_AMOUNT, "");

        assertEq(carbonCredit.balanceOf(user1, CLASS_ID), MINT_AMOUNT - RETIRE_AMOUNT);
        assertEq(carbonCredit.balanceOf(user2, CLASS_ID), RETIRE_AMOUNT);
    }

    function testPause() public {
        vm.prank(pauser);
        carbonCredit.pause();

        assertTrue(carbonCredit.paused());

        vm.prank(issuer);
        vm.expectRevert();
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);
    }

    function testUnpause() public {
        vm.prank(pauser);
        carbonCredit.pause();

        vm.prank(pauser);
        carbonCredit.unpause();

        assertFalse(carbonCredit.paused());

        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);
    }

    function testOnlyIssuerCanMint() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotIssuer.selector);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);
    }

    function testOnlyBurnerCanRetire() public {
        // First mint some credits
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        vm.prank(user1);
        vm.expectRevert(Errors.NotBurner.selector);
        carbonCredit.retire(CLASS_ID, user1, RETIRE_AMOUNT, retirementData);
    }

    function testOnlyPauserCanPause() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotPauser.selector);
        carbonCredit.pause();
    }

    function testOnlyAdminCanSetClassURI() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotAdmin.selector);
        carbonCredit.setClassURI(CLASS_ID, "https://new-uri.com");
    }

    function testSetClassURI() public {
        string memory newURI = "https://new-uri.com";
        
        vm.prank(admin);
        carbonCredit.setClassURI(CLASS_ID, newURI);

        assertEq(carbonCredit.uri(CLASS_ID), newURI);
    }

    function testZeroAmountMint() public {
        vm.prank(issuer);
        vm.expectRevert(Errors.AmountZero.selector);
        carbonCredit.mint(CLASS_ID, user1, 0, issuanceData);
    }

    function testZeroAmountRetire() public {
        vm.prank(burner);
        vm.expectRevert(Errors.AmountZero.selector);
        carbonCredit.retire(CLASS_ID, user1, 0, retirementData);
    }

    function testZeroClassId() public {
        vm.prank(issuer);
        vm.expectRevert(Errors.InvalidClassId.selector);
        carbonCredit.mint(0, user1, MINT_AMOUNT, issuanceData);
    }

    function testInvalidIssuanceData() public {
        Types.IssuanceData memory invalidData = Types.IssuanceData({
            projectIdHash: bytes32(0), // Invalid
            vintageStart: 1704067200,
            vintageEnd: 1735689600,
            factorRefHash: keccak256("TEST_METHODOLOGY"),
            issuanceEvidence: keccak256("TEST_EVIDENCE"),
            offchainRef: "https://test.example.com/project"
        });

        vm.prank(issuer);
        vm.expectRevert(Errors.InvalidIssuanceData.selector);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, invalidData);
    }

    function testInvalidRetirementData() public {
        Types.RetirementData memory invalidData = Types.RetirementData({
            purposeHash: bytes32(0), // Invalid
            beneficiaryHash: keccak256("TEST_BENEFICIARY"),
            certificateHash: keccak256("TEST_CERTIFICATE"),
            offchainRef: "https://test.example.com/retirement"
        });

        vm.prank(burner);
        vm.expectRevert(Errors.InvalidRetirementData.selector);
        carbonCredit.retire(CLASS_ID, user1, RETIRE_AMOUNT, invalidData);
    }

    function testInvariantTotalRetiredLessThanOrEqualTotalIssued() public {
        // This test ensures the invariant: totalRetired <= totalIssued
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);

        vm.prank(burner);
        carbonCredit.retire(CLASS_ID, user1, RETIRE_AMOUNT, retirementData);

        assertLe(carbonCredit.totalRetired(CLASS_ID), carbonCredit.totalIssued(CLASS_ID));
    }

    function testFuzzMintRetire(uint256 amount, uint256 retireAmount) public {
        vm.assume(amount > 0 && amount <= 1000000);
        vm.assume(retireAmount > 0 && retireAmount <= amount);

        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, amount, issuanceData);

        vm.prank(burner);
        carbonCredit.retire(CLASS_ID, user1, retireAmount, retirementData);

        assertEq(carbonCredit.balanceOf(user1, CLASS_ID), amount - retireAmount);
        assertEq(carbonCredit.totalIssued(CLASS_ID), amount);
        assertEq(carbonCredit.totalRetired(CLASS_ID), retireAmount);
    }

    function testBatchOperations() public {
        uint256[] memory ids = new uint256[](2);
        uint256[] memory amounts = new uint256[](2);
        
        ids[0] = CLASS_ID;
        ids[1] = CLASS_ID + 1;
        amounts[0] = MINT_AMOUNT;
        amounts[1] = MINT_AMOUNT;

        // Mint to user1
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID, user1, MINT_AMOUNT, issuanceData);
        
        vm.prank(issuer);
        carbonCredit.mint(CLASS_ID + 1, user1, MINT_AMOUNT, issuanceData);

        // Batch transfer to user2
        vm.prank(user1);
        carbonCredit.safeBatchTransferFrom(user1, user2, ids, amounts, "");

        assertEq(carbonCredit.balanceOf(user2, CLASS_ID), MINT_AMOUNT);
        assertEq(carbonCredit.balanceOf(user2, CLASS_ID + 1), MINT_AMOUNT);
    }
}
