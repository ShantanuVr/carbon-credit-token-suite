// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/**
 * @title Errors
 * @dev Custom error definitions for the carbon credit system
 * @notice This library defines all custom errors used across the contracts for gas efficiency
 */
library Errors {
    // Access control errors
    error NotAuthorized();
    error NotIssuer();
    error NotBurner();
    error NotPauser();
    error NotEvidenceRole();
    error NotAdmin();

    // Input validation errors
    error AmountZero();
    error InvalidClassId();
    error InvalidAddress();
    error InvalidData();
    error InvalidIssuanceData();
    error InvalidRetirementData();
    error InvalidClassInfo();

    // State errors
    error Paused();
    error NotPaused();
    error UnderflowRetire();
    error ClassNotExists();
    error ClassAlreadyExists();

    // Operation errors
    error TransferFailed();
    error MintFailed();
    error BurnFailed();
    error AnchorFailed();

    // Upgrade errors
    error UpgradeNotAuthorized();
    error InvalidImplementation();
    error StorageLayoutChanged();

    // Evidence errors
    error TopicNotFound();
    error IndexOutOfBounds();
    error InvalidTopic();
    error InvalidHash();
    error InvalidURI();

    // Role errors
    error RoleAlreadyGranted();
    error RoleNotGranted();
    error CannotRevokeSelf();

    // Contract errors
    error ContractNotSet();
    error InvalidContract();
    error InitializationFailed();
}
