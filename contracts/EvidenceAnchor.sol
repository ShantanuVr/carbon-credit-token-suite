// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "./interfaces/IEvidenceAnchor.sol";
import "./utils/Types.sol";
import "./utils/Errors.sol";

/**
 * @title EvidenceAnchor
 * @dev Contract for anchoring evidence hashes on-chain
 * @notice This contract provides append-only anchoring of evidence hashes for auditability
 * @author Carbon Credit Token Suite
 */
contract EvidenceAnchor is
    IEvidenceAnchor,
    AccessControl,
    Pausable
{
    using Types for Types.AnchorData;

    // Role definitions
    bytes32 public constant EVIDENCE_ROLE = keccak256("EVIDENCE_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    // Storage variables
    mapping(bytes32 => Types.AnchorData[]) private _anchors;
    mapping(bytes32 => uint256) private _anchorCounts;

    // Events
    event EvidenceRoleGranted(address indexed account);
    event EvidenceRoleRevoked(address indexed account);

    // Modifiers
    modifier onlyEvidenceRole() {
        if (!hasRole(EVIDENCE_ROLE, msg.sender)) {
            revert Errors.NotEvidenceRole();
        }
        _;
    }

    modifier onlyPauser() {
        if (!hasRole(PAUSER_ROLE, msg.sender)) {
            revert Errors.NotPauser();
        }
        _;
    }

    modifier onlyAdmin() {
        if (!hasRole(DEFAULT_ADMIN_ROLE, msg.sender)) {
            revert Errors.NotAdmin();
        }
        _;
    }

    modifier validTopic(bytes32 topic) {
        if (topic == bytes32(0)) {
            revert Errors.InvalidTopic();
        }
        _;
    }

    modifier validHash(bytes32 hash) {
        if (hash == bytes32(0)) {
            revert Errors.InvalidHash();
        }
        _;
    }

    constructor(address admin) {
        if (admin == address(0)) revert Errors.InvalidAddress();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
    }

    /**
     * @dev Anchors evidence with a topic, hash, and URI
     * @param topic The topic identifier for the evidence
     * @param hash The hash of the evidence
     * @param uri The URI reference to the evidence
     */
    function anchor(
        bytes32 topic,
        bytes32 hash,
        string calldata uri
    ) external override onlyEvidenceRole validTopic(topic) validHash(hash) whenNotPaused {
        uint256 blockTime = block.timestamp;
        
        Types.AnchorData memory anchorData = Types.AnchorData({
            hash: hash,
            uri: uri,
            blockTime: blockTime
        });

        _anchors[topic].push(anchorData);
        _anchorCounts[topic]++;

        emit Anchored(topic, hash, uri, blockTime);
    }

    /**
     * @dev Returns the number of anchors for a specific topic
     * @param topic The topic identifier
     * @return The number of anchors for the topic
     */
    function getAnchorCount(bytes32 topic) external view override returns (uint256) {
        return _anchorCounts[topic];
    }

    /**
     * @dev Returns the anchor data for a specific topic and index
     * @param topic The topic identifier
     * @param index The index of the anchor
     * @return hash The hash of the evidence
     * @return uri The URI reference to the evidence
     * @return blockTime The block timestamp when the evidence was anchored
     */
    function getAnchor(
        bytes32 topic,
        uint256 index
    ) external view override returns (bytes32 hash, string memory uri, uint256 blockTime) {
        if (_anchorCounts[topic] == 0) revert Errors.TopicNotFound();
        if (index >= _anchorCounts[topic]) revert Errors.IndexOutOfBounds();

        Types.AnchorData memory anchorData = _anchors[topic][index];
        return (anchorData.hash, anchorData.uri, anchorData.blockTime);
    }

    /**
     * @dev Returns the latest anchor for a specific topic
     * @param topic The topic identifier
     * @return hash The hash of the latest evidence
     * @return uri The URI reference to the latest evidence
     * @return blockTime The block timestamp when the latest evidence was anchored
     */
    function getLatestAnchor(
        bytes32 topic
    ) external view override returns (bytes32 hash, string memory uri, uint256 blockTime) {
        if (_anchorCounts[topic] == 0) revert Errors.TopicNotFound();

        uint256 latestIndex = _anchorCounts[topic] - 1;
        Types.AnchorData memory anchorData = _anchors[topic][latestIndex];
        return (anchorData.hash, anchorData.uri, anchorData.blockTime);
    }

    /**
     * @dev Returns all anchors for a specific topic
     * @param topic The topic identifier
     * @return anchors Array of anchor data
     */
    function getAllAnchors(bytes32 topic) external view returns (Types.AnchorData[] memory anchors) {
        return _anchors[topic];
    }

    /**
     * @dev Returns anchors for a specific topic within a range
     * @param topic The topic identifier
     * @param startIndex The starting index
     * @param endIndex The ending index (exclusive)
     * @return anchors Array of anchor data within the range
     */
    function getAnchorsRange(
        bytes32 topic,
        uint256 startIndex,
        uint256 endIndex
    ) external view returns (Types.AnchorData[] memory anchors) {
        if (_anchorCounts[topic] == 0) revert Errors.TopicNotFound();
        if (startIndex >= _anchorCounts[topic]) revert Errors.IndexOutOfBounds();
        if (endIndex > _anchorCounts[topic]) revert Errors.IndexOutOfBounds();
        if (startIndex >= endIndex) revert Errors.IndexOutOfBounds();

        uint256 length = endIndex - startIndex;
        anchors = new Types.AnchorData[](length);
        
        for (uint256 i = 0; i < length; i++) {
            anchors[i] = _anchors[topic][startIndex + i];
        }
    }

    /**
     * @dev Pauses the contract
     */
    function pause() external onlyPauser {
        _pause();
    }

    /**
     * @dev Unpauses the contract
     */
    function unpause() external onlyPauser {
        _unpause();
    }


    /**
     * @dev Returns true if the contract supports the interface
     * @param interfaceId The interface identifier
     * @return True if the contract supports the interface
     */
    function supportsInterface(bytes4 interfaceId) public view override(AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
