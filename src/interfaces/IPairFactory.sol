// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// @title IPairFactory
/// @notice Interface for the AMM PairFactory contract
/// @dev Responsible for deploying and tracking Pair contracts
interface IPairFactory {
    // -------------------- ERRORS --------------------

    /// @dev Reverts when both tokens are identical
    error IdenticalTokens();

    /// @dev Reverts when a pair already exists
    error TokenAlreadyExists();

    /// @dev Reverts when provided token addresses are invalid
    /// @param tokenX Address of token X
    /// @param tokenY Address of token Y
    error InvalidToken(address tokenX, address tokenY);

    // -------------------- EVENTS --------------------

    /// @notice Emitted when a new Pair is created
    /// @param tokenZero Canonicalized token0
    /// @param tokenOne Canonicalized token1
    /// @param pair Address of the deployed Pair contract
    event PairCreated(address indexed tokenZero, address indexed tokenOne, address indexed pair);

    // -------------------- EXTERNAL FUNCTIONS --------------------

    /**
     * @notice Creates a new Pair contract for tokenX and tokenY
     * @param _tokenX Address of token X
     * @param _tokenY Address of token Y
     * @return The address of the newly created Pair contract
     */
    function createPair(address _tokenX, address _tokenY) external returns (address);

    /**
     * @notice Returns the Pair contract address for a given token pair
     * @param _tokenX Address of token X
     * @param _tokenY Address of token Y
     * @return The address of the Pair contract, or zero address if none exists
     */
    function getPair(address _tokenX, address _tokenY) external view returns (address);
}
