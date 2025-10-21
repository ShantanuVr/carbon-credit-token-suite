// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "./interfaces/ICarbonCredit1155.sol";
import "./interfaces/IRegistryAuthority.sol";
import "./utils/Types.sol";
import "./utils/Errors.sol";

/**
 * @title CarbonCredit1155
 * @dev ERC-1155 implementation for carbon credit tokens
 * @notice This contract manages carbon credit issuance, transfer, and retirement with strict role control
 * @author Carbon Credit Token Suite
 */
contract CarbonCredit1155 is
    ICarbonCredit1155,
    ERC1155,
    AccessControl,
    Pausable,
    ReentrancyGuard
{
    using Types for Types.IssuanceData;
    using Types for Types.RetirementData;
    using Types for Types.ClassInfo;

    // Role definitions
    bytes32 public constant ISSUER_ROLE = keccak256("ISSUER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");

    // Storage variables
    mapping(uint256 => uint256) public totalIssued;
    mapping(uint256 => uint256) public totalRetired;
    mapping(uint256 => Types.ClassInfo) public classInfo;
    mapping(uint256 => string) private _classURIs;

    // Registry authority contract
    address public registryAuthority;

    // Events
    event RegistryAuthoritySet(address indexed oldAuthority, address indexed newAuthority);

    // Modifiers
    modifier onlyIssuer() {
        if (!IRegistryAuthority(registryAuthority).hasRole(ISSUER_ROLE, msg.sender)) {
            revert Errors.NotIssuer();
        }
        _;
    }

    modifier onlyBurner() {
        if (!IRegistryAuthority(registryAuthority).hasRole(BURNER_ROLE, msg.sender)) {
            revert Errors.NotBurner();
        }
        _;
    }

    modifier onlyPauser() {
        if (!IRegistryAuthority(registryAuthority).hasRole(PAUSER_ROLE, msg.sender)) {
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

    modifier validAmount(uint256 amount) {
        if (amount == 0) {
            revert Errors.AmountZero();
        }
        _;
    }

    modifier validClassId(uint256 classId) {
        if (classId == 0) {
            revert Errors.InvalidClassId();
        }
        _;
    }

    /// @custom:oz-upgrades-unsafe-allow constructor
    constructor(
        address admin,
        address authority,
        string memory baseURI
    ) ERC1155(baseURI) {
        if (admin == address(0)) revert Errors.InvalidAddress();
        if (authority == address(0)) revert Errors.InvalidAddress();

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        registryAuthority = authority;

        emit RegistryAuthoritySet(address(0), authority);
    }

    /**
     * @dev Mints carbon credits for a specific class
     * @param classId The credit class identifier
     * @param to The address to mint credits to
     * @param amount The amount of credits to mint
     * @param data The issuance data containing project and vintage information
     */
    function mint(
        uint256 classId,
        address to,
        uint256 amount,
        Types.IssuanceData calldata data
    ) external override onlyIssuer validAmount(amount) validClassId(classId) whenNotPaused nonReentrant {
        if (to == address(0)) revert Errors.InvalidAddress();
        if (!data.isValidIssuanceData()) revert Errors.InvalidIssuanceData();

        // Set class info on first mint
        if (totalIssued[classId] == 0) {
            classInfo[classId] = Types.ClassInfo({
                projectIdHash: data.projectIdHash,
                vintageStart: data.vintageStart,
                vintageEnd: data.vintageEnd
            });
        }

        totalIssued[classId] += amount;
        _mint(to, classId, amount, "");

        emit Issued(msg.sender, classId, to, amount, data);
    }

    /**
     * @dev Retires (burns) carbon credits for a specific class
     * @param classId The credit class identifier
     * @param from The address to retire credits from
     * @param amount The amount of credits to retire
     * @param data The retirement data containing purpose and beneficiary information
     */
    function retire(
        uint256 classId,
        address from,
        uint256 amount,
        Types.RetirementData calldata data
    ) external override onlyBurner validAmount(amount) validClassId(classId) whenNotPaused nonReentrant {
        if (from == address(0)) revert Errors.InvalidAddress();
        if (!data.isValidRetirementData()) revert Errors.InvalidRetirementData();

        uint256 balance = balanceOf(from, classId);
        if (balance < amount) revert Errors.UnderflowRetire();

        totalRetired[classId] += amount;
        _burn(from, classId, amount);

        emit Retired(msg.sender, classId, from, amount, data);
    }


    /**
     * @dev Returns the class information for a specific class
     * @param classId The credit class identifier
     * @return The class information containing project ID hash and vintage dates
     */
    function getClassInfo(uint256 classId) external view override returns (Types.ClassInfo memory) {
        return classInfo[classId];
    }

    /**
     * @dev Sets the URI for a specific class
     * @param classId The credit class identifier
     * @param classURI The URI for the class metadata
     */
    function setClassURI(uint256 classId, string calldata classURI) external override onlyAdmin {
        _classURIs[classId] = classURI;
        emit ClassURISet(classId, classURI);
    }

    /**
     * @dev Returns the URI for a specific class
     * @param classId The credit class identifier
     * @return The URI for the class metadata
     */
    function uri(uint256 classId) public view override returns (string memory) {
        string memory classURI = _classURIs[classId];
        if (bytes(classURI).length > 0) {
            return classURI;
        }
        return super.uri(classId);
    }

    /**
     * @dev Sets the registry authority contract address
     * @param newAuthority The new registry authority contract address
     */
    function setRegistryAuthority(address newAuthority) external onlyAdmin {
        if (newAuthority == address(0)) revert Errors.InvalidAddress();
        address oldAuthority = registryAuthority;
        registryAuthority = newAuthority;
        emit RegistryAuthoritySet(oldAuthority, newAuthority);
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
    function supportsInterface(
        bytes4 interfaceId
    ) public view override(ERC1155, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
