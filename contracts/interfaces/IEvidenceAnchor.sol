// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title IEvidenceAnchor
 * @dev Interface for the Evidence Anchor contract
 * @notice This interface defines the functionality for anchoring evidence hashes on-chain
 */
interface IEvidenceAnchor {
    /**
     * @dev Emitted when evidence is anchored
     * @param topic The topic identifier for the evidence
     * @param hash The hash of the evidence
     * @param uri The URI reference to the evidence
     * @param blockTime The block timestamp when the evidence was anchored
     */
    event Anchored(
        bytes32 indexed topic,
        bytes32 indexed hash,
        string uri,
        uint256 indexed blockTime
    );

    /**
     * @dev Anchors evidence with a topic, hash, and URI
     * @param topic The topic identifier for the evidence
     * @param hash The hash of the evidence
     * @param uri The URI reference to the evidence
     * @notice Only accounts with EVIDENCE_ROLE can call this function
     */
    function anchor(bytes32 topic, bytes32 hash, string calldata uri) external;

    /**
     * @dev Returns the number of anchors for a specific topic
     * @param topic The topic identifier
     * @return The number of anchors for the topic
     */
    function getAnchorCount(bytes32 topic) external view returns (uint256);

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
    ) external view returns (bytes32 hash, string memory uri, uint256 blockTime);

    /**
     * @dev Returns the latest anchor for a specific topic
     * @param topic The topic identifier
     * @return hash The hash of the latest evidence
     * @return uri The URI reference to the latest evidence
     * @return blockTime The block timestamp when the latest evidence was anchored
     */
    function getLatestAnchor(
        bytes32 topic
    ) external view returns (bytes32 hash, string memory uri, uint256 blockTime);

    /**
     * @dev Pauses the contract
     * @notice Only accounts with PAUSER_ROLE can call this function
     */
    function pause() external;

    /**
     * @dev Unpauses the contract
     * @notice Only accounts with PAUSER_ROLE can call this function
     */
    function unpause() external;
}
