// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../contracts/EvidenceAnchor.sol";
import "../contracts/utils/Types.sol";
import "../contracts/utils/Errors.sol";

/**
 * @title EvidenceAnchorTest
 * @dev Test suite for the EvidenceAnchor contract
 * @notice Tests evidence anchoring, retrieval, and role management
 * @author Carbon Credit Token Suite
 */
contract EvidenceAnchorTest is Test {
    EvidenceAnchor public evidenceAnchor;

    address public admin;
    address public evidenceRole;
    address public pauser;
    address public user1;

    bytes32 public constant TOPIC_1 = keccak256("IOT:SOLAR_FARM:2024-09");
    bytes32 public constant TOPIC_2 = keccak256("AUDIT:WIND_FARM:2024-Q3");
    bytes32 public constant HASH_1 = keccak256("EVIDENCE_HASH_1");
    bytes32 public constant HASH_2 = keccak256("EVIDENCE_HASH_2");
    string public constant URI_1 = "https://ipfs.io/ipfs/QmEvidence1";
    string public constant URI_2 = "https://ipfs.io/ipfs/QmEvidence2";

    event Anchored(
        bytes32 indexed topic,
        bytes32 indexed hash,
        string uri,
        uint256 indexed blockTime
    );

    function setUp() public {
        admin = address(0x1);
        evidenceRole = address(0x2);
        pauser = address(0x3);
        user1 = address(0x4);

        // Deploy and initialize contract
        evidenceAnchor = new EvidenceAnchor(admin);

        // Grant roles
        vm.startPrank(admin);
        evidenceAnchor.grantRole(evidenceAnchor.EVIDENCE_ROLE(), evidenceRole);
        evidenceAnchor.grantRole(evidenceAnchor.PAUSER_ROLE(), pauser);
        vm.stopPrank();
    }

    function testInitialization() public {
        assertTrue(evidenceAnchor.hasRole(evidenceAnchor.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(evidenceAnchor.hasRole(evidenceAnchor.EVIDENCE_ROLE(), evidenceRole));
        assertTrue(evidenceAnchor.hasRole(evidenceAnchor.PAUSER_ROLE(), pauser));
    }

    function testAnchor() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        assertEq(evidenceAnchor.getAnchorCount(TOPIC_1), 1);
        
        (bytes32 hash, string memory uri, uint256 blockTime) = evidenceAnchor.getAnchor(TOPIC_1, 0);
        assertEq(hash, HASH_1);
        assertEq(uri, URI_1);
        assertEq(blockTime, block.timestamp);
    }

    function testAnchorEmitsEvent() public {
        vm.expectEmit(true, true, false, true);
        emit Anchored(TOPIC_1, HASH_1, URI_1, block.timestamp);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);
    }

    function testMultipleAnchorsSameTopic() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_2, URI_2);

        assertEq(evidenceAnchor.getAnchorCount(TOPIC_1), 2);
        
        (bytes32 hash1, string memory uri1,) = evidenceAnchor.getAnchor(TOPIC_1, 0);
        (bytes32 hash2, string memory uri2,) = evidenceAnchor.getAnchor(TOPIC_1, 1);
        
        assertEq(hash1, HASH_1);
        assertEq(uri1, URI_1);
        assertEq(hash2, HASH_2);
        assertEq(uri2, URI_2);
    }

    function testMultipleAnchorsDifferentTopics() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_2, HASH_2, URI_2);

        assertEq(evidenceAnchor.getAnchorCount(TOPIC_1), 1);
        assertEq(evidenceAnchor.getAnchorCount(TOPIC_2), 1);
    }

    function testGetLatestAnchor() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_2, URI_2);

        (bytes32 hash, string memory uri,) = evidenceAnchor.getLatestAnchor(TOPIC_1);
        assertEq(hash, HASH_2);
        assertEq(uri, URI_2);
    }

    function testGetAllAnchors() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_2, URI_2);

        Types.AnchorData[] memory anchors = evidenceAnchor.getAllAnchors(TOPIC_1);
        assertEq(anchors.length, 2);
        assertEq(anchors[0].hash, HASH_1);
        assertEq(anchors[0].uri, URI_1);
        assertEq(anchors[1].hash, HASH_2);
        assertEq(anchors[1].uri, URI_2);
    }

    function testGetAnchorsRange() public {
        // Add 5 anchors
        for (uint256 i = 0; i < 5; i++) {
            vm.prank(evidenceRole);
            evidenceAnchor.anchor(TOPIC_1, keccak256(abi.encodePacked("hash", i)), string(abi.encodePacked("uri", i)));
        }

        Types.AnchorData[] memory anchors = evidenceAnchor.getAnchorsRange(TOPIC_1, 1, 4);
        assertEq(anchors.length, 3);
        assertEq(anchors[0].hash, keccak256(abi.encodePacked("hash", uint256(1))));
        assertEq(anchors[1].hash, keccak256(abi.encodePacked("hash", uint256(2))));
        assertEq(anchors[2].hash, keccak256(abi.encodePacked("hash", uint256(3))));
    }

    function testPause() public {
        vm.prank(pauser);
        evidenceAnchor.pause();

        assertTrue(evidenceAnchor.paused());

        vm.prank(evidenceRole);
        vm.expectRevert();
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);
    }

    function testUnpause() public {
        vm.prank(pauser);
        evidenceAnchor.pause();

        vm.prank(pauser);
        evidenceAnchor.unpause();

        assertFalse(evidenceAnchor.paused());

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);
    }

    function testOnlyEvidenceRoleCanAnchor() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotEvidenceRole.selector);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);
    }

    function testOnlyPauserCanPause() public {
        vm.prank(user1);
        vm.expectRevert(Errors.NotPauser.selector);
        evidenceAnchor.pause();
    }

    function testOnlyPauserCanUnpause() public {
        vm.prank(pauser);
        evidenceAnchor.pause();

        vm.prank(user1);
        vm.expectRevert(Errors.NotPauser.selector);
        evidenceAnchor.unpause();
    }

    function testTopicNotFound() public {
        vm.expectRevert(Errors.TopicNotFound.selector);
        evidenceAnchor.getAnchor(TOPIC_1, 0);

        vm.expectRevert(Errors.TopicNotFound.selector);
        evidenceAnchor.getLatestAnchor(TOPIC_1);
    }

    function testIndexOutOfBounds() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.expectRevert(Errors.IndexOutOfBounds.selector);
        evidenceAnchor.getAnchor(TOPIC_1, 1);
    }

    function testInvalidTopic() public {
        vm.prank(evidenceRole);
        vm.expectRevert(Errors.InvalidTopic.selector);
        evidenceAnchor.anchor(bytes32(0), HASH_1, URI_1);
    }

    function testInvalidHash() public {
        vm.prank(evidenceRole);
        vm.expectRevert(Errors.InvalidHash.selector);
        evidenceAnchor.anchor(TOPIC_1, bytes32(0), URI_1);
    }

    function testGetAnchorsRangeInvalidIndices() public {
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        vm.expectRevert(Errors.IndexOutOfBounds.selector);
        evidenceAnchor.getAnchorsRange(TOPIC_1, 1, 2);

        vm.expectRevert(Errors.IndexOutOfBounds.selector);
        evidenceAnchor.getAnchorsRange(TOPIC_1, 0, 2);

        vm.expectRevert(Errors.IndexOutOfBounds.selector);
        evidenceAnchor.getAnchorsRange(TOPIC_1, 1, 0);
    }

    function testFuzzAnchor(bytes32 topic, bytes32 hash, string memory uri) public {
        vm.assume(topic != bytes32(0));
        vm.assume(hash != bytes32(0));
        vm.assume(bytes(uri).length > 0);

        vm.prank(evidenceRole);
        evidenceAnchor.anchor(topic, hash, uri);

        assertEq(evidenceAnchor.getAnchorCount(topic), 1);
        
        (bytes32 retrievedHash, string memory retrievedUri,) = evidenceAnchor.getAnchor(topic, 0);
        assertEq(retrievedHash, hash);
        assertEq(retrievedUri, uri);
    }

    function testFuzzMultipleAnchors(uint256 count) public {
        vm.assume(count > 0 && count <= 100);

        for (uint256 i = 0; i < count; i++) {
            vm.prank(evidenceRole);
            evidenceAnchor.anchor(TOPIC_1, keccak256(abi.encodePacked("hash", i)), string(abi.encodePacked("uri", i)));
        }

        assertEq(evidenceAnchor.getAnchorCount(TOPIC_1), count);
        
        (bytes32 hash, string memory uri, uint256 blockTime) = evidenceAnchor.getLatestAnchor(TOPIC_1);
        assertEq(hash, keccak256(abi.encodePacked("hash", count - 1)));
    }

    function testGasOptimization() public {
        // Test that anchoring is gas efficient
        uint256 gasBefore = gasleft();
        
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);
        
        uint256 gasUsed = gasBefore - gasleft();
        console.log("Gas used for anchor:", gasUsed);
        
        // Should be reasonable (less than 200k gas)
        assertLt(gasUsed, 200000);
    }

    function testStorageLayout() public {
        // Test that storage layout is efficient
        vm.prank(evidenceRole);
        evidenceAnchor.anchor(TOPIC_1, HASH_1, URI_1);

        // Verify that data is stored correctly
        Types.AnchorData[] memory anchors = evidenceAnchor.getAllAnchors(TOPIC_1);
        assertEq(anchors.length, 1);
        assertEq(anchors[0].hash, HASH_1);
        assertEq(anchors[0].uri, URI_1);
        assertEq(anchors[0].blockTime, block.timestamp);
    }
}
