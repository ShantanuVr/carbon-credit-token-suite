// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title Types
 * @dev Common data structures used across the carbon credit system
 * @notice This library defines the core data types for carbon credit issuance and retirement
 */
library Types {
    /**
     * @dev Data structure for carbon credit issuance
     * @param projectIdHash Hash of the project identifier (no PII on-chain)
     * @param vintageStart Start timestamp of the vintage period (uint64 for gas efficiency)
     * @param vintageEnd End timestamp of the vintage period (uint64 for gas efficiency)
     * @param factorRefHash Hash reference to emission factors/methodology
     * @param issuanceEvidence Merkle root or CID hash of issuance evidence
     * @param offchainRef Optional URI reference to off-chain documentation
     */
    struct IssuanceData {
        bytes32 projectIdHash;
        uint64 vintageStart;
        uint64 vintageEnd;
        bytes32 factorRefHash;
        bytes32 issuanceEvidence;
        string offchainRef;
    }

    /**
     * @dev Data structure for carbon credit retirement
     * @param purposeHash Hash of the retirement purpose (no PII on-chain)
     * @param beneficiaryHash Hash of the beneficiary information
     * @param certificateHash Optional hash of the retirement certificate
     * @param offchainRef Optional URI reference to retirement documentation
     */
    struct RetirementData {
        bytes32 purposeHash;
        bytes32 beneficiaryHash;
        bytes32 certificateHash;
        string offchainRef;
    }

    /**
     * @dev Data structure for class information
     * @param projectIdHash Hash of the project identifier
     * @param vintageStart Start timestamp of the vintage period
     * @param vintageEnd End timestamp of the vintage period
     */
    struct ClassInfo {
        bytes32 projectIdHash;
        uint64 vintageStart;
        uint64 vintageEnd;
    }

    /**
     * @dev Data structure for anchored evidence
     * @param hash The hash of the evidence
     * @param uri The URI reference to the evidence
     * @param blockTime The block timestamp when the evidence was anchored
     */
    struct AnchorData {
        bytes32 hash;
        string uri;
        uint256 blockTime;
    }

    /**
     * @dev Validates that issuance data is properly formatted
     * @param data The issuance data to validate
     * @return True if valid, false otherwise
     */
    function isValidIssuanceData(IssuanceData memory data) internal pure returns (bool) {
        return data.projectIdHash != bytes32(0) &&
               data.vintageStart > 0 &&
               data.vintageEnd > data.vintageStart &&
               data.factorRefHash != bytes32(0) &&
               data.issuanceEvidence != bytes32(0);
    }

    /**
     * @dev Validates that retirement data is properly formatted
     * @param data The retirement data to validate
     * @return True if valid, false otherwise
     */
    function isValidRetirementData(RetirementData memory data) internal pure returns (bool) {
        return data.purposeHash != bytes32(0) && data.beneficiaryHash != bytes32(0);
    }

    /**
     * @dev Validates that class info is properly formatted
     * @param info The class info to validate
     * @return True if valid, false otherwise
     */
    function isValidClassInfo(ClassInfo memory info) internal pure returns (bool) {
        return info.projectIdHash != bytes32(0) &&
               info.vintageStart > 0 &&
               info.vintageEnd > info.vintageStart;
    }
}
