// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "../utils/Types.sol";

/**
 * @title ICarbonCredit1155
 * @dev Interface for the Carbon Credit ERC-1155 token contract
 * @notice This interface defines the core functionality for carbon credit issuance, transfer, and retirement
 */
interface ICarbonCredit1155 {
    /**
     * @dev Emitted when carbon credits are issued (minted)
     * @param issuer The address that issued the credits
     * @param classId The credit class identifier
     * @param to The address that received the credits
     * @param amount The amount of credits issued
     * @param data The issuance data containing project and vintage information
     */
    event Issued(
        address indexed issuer,
        uint256 indexed classId,
        address indexed to,
        uint256 amount,
        Types.IssuanceData data
    );

    /**
     * @dev Emitted when carbon credits are retired (burned)
     * @param operator The address that performed the retirement
     * @param classId The credit class identifier
     * @param from The address that held the credits
     * @param amount The amount of credits retired
     * @param data The retirement data containing purpose and beneficiary information
     */
    event Retired(
        address indexed operator,
        uint256 indexed classId,
        address indexed from,
        uint256 amount,
        Types.RetirementData data
    );

    /**
     * @dev Emitted when a class URI is set
     * @param classId The credit class identifier
     * @param newUri The new URI for the class metadata
     */
    event ClassURISet(uint256 indexed classId, string newUri);

    /**
     * @dev Mints carbon credits for a specific class
     * @param classId The credit class identifier
     * @param to The address to mint credits to
     * @param amount The amount of credits to mint
     * @param data The issuance data containing project and vintage information
     * @notice Only accounts with ISSUER_ROLE can call this function
     */
    function mint(
        uint256 classId,
        address to,
        uint256 amount,
        Types.IssuanceData calldata data
    ) external;

    /**
     * @dev Retires (burns) carbon credits for a specific class
     * @param classId The credit class identifier
     * @param from The address to retire credits from
     * @param amount The amount of credits to retire
     * @param data The retirement data containing purpose and beneficiary information
     * @notice Only accounts with BURNER_ROLE can call this function
     */
    function retire(
        uint256 classId,
        address from,
        uint256 amount,
        Types.RetirementData calldata data
    ) external;

    /**
     * @dev Returns the total amount of credits issued for a specific class
     * @param classId The credit class identifier
     * @return The total amount of credits issued
     */
    function totalIssued(uint256 classId) external view returns (uint256);

    /**
     * @dev Returns the total amount of credits retired for a specific class
     * @param classId The credit class identifier
     * @return The total amount of credits retired
     */
    function totalRetired(uint256 classId) external view returns (uint256);

    /**
     * @dev Returns the class information for a specific class
     * @param classId The credit class identifier
     * @return The class information containing project ID hash and vintage dates
     */
    function getClassInfo(uint256 classId) external view returns (Types.ClassInfo memory);

    /**
     * @dev Sets the URI for a specific class
     * @param classId The credit class identifier
     * @param uri The URI for the class metadata
     * @notice Only accounts with DEFAULT_ADMIN_ROLE can call this function
     */
    function setClassURI(uint256 classId, string calldata uri) external;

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
