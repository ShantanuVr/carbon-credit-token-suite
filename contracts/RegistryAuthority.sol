// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "./interfaces/IRegistryAuthority.sol";
import "./interfaces/ICarbonCredit1155.sol";
import "./interfaces/IEvidenceAnchor.sol";
import "./utils/Errors.sol";

/**
 * @title RegistryAuthority
 * @dev Central authority contract for managing roles and coordinating system operations
 * @notice This contract serves as the gatekeeper for roles and optional upgradeability coordination
 * @author Carbon Credit Token Suite
 */
contract RegistryAuthority is
    IRegistryAuthority,
    AccessControl,
    Pausable
{
    // Role definitions
    bytes32 public constant ISSUER_ROLE = keccak256("ISSUER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant EVIDENCE_ROLE = keccak256("EVIDENCE_ROLE");

    // Contract addresses
    address public carbonCredit;
    address public evidenceAnchor;

    // Events
    event CarbonCreditSet(address indexed oldContract, address indexed newContract);
    event EvidenceAnchorSet(address indexed oldContract, address indexed newContract);
    event RolesBatchUpdated(bytes32 indexed role, address[] accounts, bool enabled);

    // Modifiers
    modifier onlyAdmin() {
        if (!hasRole(DEFAULT_ADMIN_ROLE, msg.sender)) {
            revert Errors.NotAdmin();
        }
        _;
    }

    modifier onlyPauser() {
        if (!hasRole(PAUSER_ROLE, msg.sender)) {
            revert Errors.NotPauser();
        }
        _;
    }

    modifier validAddress(address addr) {
        if (addr == address(0)) {
            revert Errors.InvalidAddress();
        }
        _;
    }

    constructor(
        address admin,
        address carbonCreditContract,
        address evidenceAnchorContract
    ) {
        if (admin == address(0)) revert Errors.InvalidAddress();
        if (carbonCreditContract == address(0)) revert Errors.InvalidAddress();
        if (evidenceAnchorContract == address(0)) revert Errors.InvalidAddress();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        carbonCredit = carbonCreditContract;
        evidenceAnchor = evidenceAnchorContract;

        emit CarbonCreditSet(address(0), carbonCreditContract);
        emit EvidenceAnchorSet(address(0), evidenceAnchorContract);
    }

    /**
     * @dev Returns true if the account has the specified role
     * @param role The role to check
     * @param account The account to check
     * @return True if the account has the role, false otherwise
     */
    function hasRole(bytes32 role, address account) public view override(AccessControl, IRegistryAuthority) returns (bool) {
        return super.hasRole(role, account);
    }

    /**
     * @dev Grants a role to multiple accounts
     * @param role The role to grant
     * @param accounts The accounts to grant the role to
     */
    function grantRoleBatch(bytes32 role, address[] calldata accounts) external override onlyAdmin {
        for (uint256 i = 0; i < accounts.length; i++) {
            if (accounts[i] == address(0)) revert Errors.InvalidAddress();
            _grantRole(role, accounts[i]);
        }
        emit RolesBatchUpdated(role, accounts, true);
    }

    /**
     * @dev Revokes a role from multiple accounts
     * @param role The role to revoke
     * @param accounts The accounts to revoke the role from
     */
    function revokeRoleBatch(bytes32 role, address[] calldata accounts) external override onlyAdmin {
        for (uint256 i = 0; i < accounts.length; i++) {
            if (accounts[i] == address(0)) revert Errors.InvalidAddress();
            _revokeRole(role, accounts[i]);
        }
        emit RolesBatchUpdated(role, accounts, false);
    }

    /**
     * @dev Sets multiple pausers at once
     * @param pausers The addresses to set as pausers
     * @param enabled True to grant PAUSER_ROLE, false to revoke
     */
    function setPausers(address[] calldata pausers, bool enabled) external override onlyAdmin {
        for (uint256 i = 0; i < pausers.length; i++) {
            if (pausers[i] == address(0)) revert Errors.InvalidAddress();
            if (enabled) {
                _grantRole(PAUSER_ROLE, pausers[i]);
            } else {
                _revokeRole(PAUSER_ROLE, pausers[i]);
            }
        }
        emit RolesBatchUpdated(PAUSER_ROLE, pausers, enabled);
    }

    /**
     * @dev Sets multiple issuers at once
     * @param issuers The addresses to set as issuers
     * @param enabled True to grant ISSUER_ROLE, false to revoke
     */
    function setIssuers(address[] calldata issuers, bool enabled) external override onlyAdmin {
        for (uint256 i = 0; i < issuers.length; i++) {
            if (issuers[i] == address(0)) revert Errors.InvalidAddress();
            if (enabled) {
                _grantRole(ISSUER_ROLE, issuers[i]);
            } else {
                _revokeRole(ISSUER_ROLE, issuers[i]);
            }
        }
        emit RolesBatchUpdated(ISSUER_ROLE, issuers, enabled);
    }

    /**
     * @dev Sets multiple burners at once
     * @param burners The addresses to set as burners
     * @param enabled True to grant BURNER_ROLE, false to revoke
     */
    function setBurners(address[] calldata burners, bool enabled) external onlyAdmin {
        for (uint256 i = 0; i < burners.length; i++) {
            if (burners[i] == address(0)) revert Errors.InvalidAddress();
            if (enabled) {
                _grantRole(BURNER_ROLE, burners[i]);
            } else {
                _revokeRole(BURNER_ROLE, burners[i]);
            }
        }
        emit RolesBatchUpdated(BURNER_ROLE, burners, enabled);
    }

    /**
     * @dev Sets multiple evidence roles at once
     * @param evidenceAccounts The addresses to set as evidence roles
     * @param enabled True to grant EVIDENCE_ROLE, false to revoke
     */
    function setEvidenceRoles(address[] calldata evidenceAccounts, bool enabled) external onlyAdmin {
        for (uint256 i = 0; i < evidenceAccounts.length; i++) {
            if (evidenceAccounts[i] == address(0)) revert Errors.InvalidAddress();
            if (enabled) {
                _grantRole(EVIDENCE_ROLE, evidenceAccounts[i]);
            } else {
                _revokeRole(EVIDENCE_ROLE, evidenceAccounts[i]);
            }
        }
        emit RolesBatchUpdated(EVIDENCE_ROLE, evidenceAccounts, enabled);
    }

    /**
     * @dev Pauses all contracts in the system
     */
    function pauseAll() external override onlyPauser {
        _pause();
        
        // Pause carbon credit contract
        if (carbonCredit != address(0)) {
            ICarbonCredit1155(carbonCredit).pause();
        }
        
        // Pause evidence anchor contract
        if (evidenceAnchor != address(0)) {
            IEvidenceAnchor(evidenceAnchor).pause();
        }
    }

    /**
     * @dev Unpauses all contracts in the system
     */
    function unpauseAll() external override onlyPauser {
        _unpause();
        
        // Unpause carbon credit contract
        if (carbonCredit != address(0)) {
            ICarbonCredit1155(carbonCredit).unpause();
        }
        
        // Unpause evidence anchor contract
        if (evidenceAnchor != address(0)) {
            IEvidenceAnchor(evidenceAnchor).unpause();
        }
    }

    /**
     * @dev Sets the carbon credit contract address
     * @param newContract The new carbon credit contract address
     */
    function setCarbonCredit(address newContract) external onlyAdmin validAddress(newContract) {
        address oldContract = carbonCredit;
        carbonCredit = newContract;
        emit CarbonCreditSet(oldContract, newContract);
    }

    /**
     * @dev Sets the evidence anchor contract address
     * @param newContract The new evidence anchor contract address
     */
    function setEvidenceAnchor(address newContract) external onlyAdmin validAddress(newContract) {
        address oldContract = evidenceAnchor;
        evidenceAnchor = newContract;
        emit EvidenceAnchorSet(oldContract, newContract);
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
