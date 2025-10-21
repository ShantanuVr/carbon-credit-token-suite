// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title IRegistryAuthority
 * @dev Interface for the Registry Authority contract
 * @notice This interface defines the role management functionality for the carbon credit system
 */
interface IRegistryAuthority {
    /**
     * @dev Returns true if the account has the specified role
     * @param role The role to check
     * @param account The account to check
     * @return True if the account has the role, false otherwise
     */
    function hasRole(bytes32 role, address account) external view returns (bool);

    /**
     * @dev Grants a role to multiple accounts
     * @param role The role to grant
     * @param accounts The accounts to grant the role to
     * @notice Only accounts with DEFAULT_ADMIN_ROLE can call this function
     */
    function grantRoleBatch(bytes32 role, address[] calldata accounts) external;

    /**
     * @dev Revokes a role from multiple accounts
     * @param role The role to revoke
     * @param accounts The accounts to revoke the role from
     * @notice Only accounts with DEFAULT_ADMIN_ROLE can call this function
     */
    function revokeRoleBatch(bytes32 role, address[] calldata accounts) external;

    /**
     * @dev Sets multiple pausers at once
     * @param pausers The addresses to set as pausers
     * @param enabled True to grant PAUSER_ROLE, false to revoke
     * @notice Only accounts with DEFAULT_ADMIN_ROLE can call this function
     */
    function setPausers(address[] calldata pausers, bool enabled) external;

    /**
     * @dev Sets multiple issuers at once
     * @param issuers The addresses to set as issuers
     * @param enabled True to grant ISSUER_ROLE, false to revoke
     * @notice Only accounts with DEFAULT_ADMIN_ROLE can call this function
     */
    function setIssuers(address[] calldata issuers, bool enabled) external;

    /**
     * @dev Pauses all contracts in the system
     * @notice Only accounts with PAUSER_ROLE can call this function
     */
    function pauseAll() external;

    /**
     * @dev Unpauses all contracts in the system
     * @notice Only accounts with PAUSER_ROLE can call this function
     */
    function unpauseAll() external;

    /**
     * @dev Returns the carbon credit contract address
     * @return The address of the carbon credit contract
     */
    function carbonCredit() external view returns (address);

    /**
     * @dev Returns the evidence anchor contract address
     * @return The address of the evidence anchor contract
     */
    function evidenceAnchor() external view returns (address);
}
