// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// @title IPair
/// @notice Interface for an AMM Pair contract
/// @dev Manages liquidity tokens, reserves, and swap logic for a token pair
interface IPair {
    // -------------------- ERRORS --------------------

    /// @dev Reverts when minting fails because calculated liquidity is zero
    error ZeroLiquidity();

    /// @dev Reverts when burning results in zero amounts for token X or token Y
    /// @param amountX The burned token X amount
    /// @param amountY The burned token Y amount
    error ZeroAmounts(uint256 amountX, uint256 amountY);

    /// @dev Reverts when a swap produces no output
    error ZeroOutput();

    /// @dev Reverts when requested output exceeds reserves
    /// @param requestedOutX Requested output of token X
    /// @param requestedOutY Requested output of token Y
    /// @param reserveX Current reserve of token X
    /// @param reserveY Current reserve of token Y
    error InsufficientReserves(uint256 requestedOutX, uint256 requestedOutY, uint256 reserveX, uint256 reserveY);

    /// @dev Reverts when no input tokens are detected in a swap
    /// @param amountInX Input amount of token X
    /// @param amountInY Input amount of token Y
    error ZeroInput(uint256 amountInX, uint256 amountInY);

    /// @dev Reverts when the invariant check fails (k after fee is less than expected)
    /// @param leftSide Expected invariant (before fee)
    /// @param rightSide Observed invariant (after fee)
    error InvariantCheckFailed(uint256 leftSide, uint256 rightSide);

    // -------------------- EXTERNAL FUNCTIONS --------------------

    /**
     * @notice Mints liquidity tokens to a recipient
     * @dev Called after tokens are transferred into the pair
     * @param _to Recipient address of the liquidity tokens
     * @return The amount of liquidity tokens minted
     */
    function mint(address _to) external returns (uint256);

    /**
     * @notice Burns liquidity tokens and withdraws underlying reserves
     * @param _to Recipient address of the withdrawn tokens
     * @return The amount of token X withdrawn
     * @return The amount of token Y withdrawn
     */
    function burn(address _to) external returns (uint256, uint256);

    /**
     * @notice Executes a token swap between X and Y
     * @dev Either `_amountOutX` or `_amountOutY` must be non-zero
     * @param _amountOutX Amount of token X to output
     * @param _amountOutY Amount of token Y to output
     * @param _to Recipient of the swapped tokens
     */
    function swap(uint256 _amountOutX, uint256 _amountOutY, address _to) external;

    /**
     * @notice Returns the current reserves of token X and token Y
     * @return Reserve of token X
     * @return Reserve of token Y
     */
    function getReserves() external view returns (uint256, uint256);

    /**
     * @notice Quotes the required output given input and reserves
     * @param _amountIn Input token amount
     * @param _reserveIn Reserve of the input token
     * @param _reserveOut Reserve of the output token
     * @return The quoted output amount
     */
    function getQuote(uint256 _amountIn, uint256 _reserveIn, uint256 _reserveOut) external pure returns (uint256);

    /**
     * @notice Returns the address of token X
     * @return Address of token X
     */
    function getTokenX() external view returns (address);

    /**
     * @notice Returns the address of token Y
     * @return Address of token Y
     */
    function getTokenY() external view returns (address);

    // -------------------- EVENTS --------------------

    /// @notice Emitted when liquidity is minted
    /// @param sender Address providing liquidity
    /// @param amountX Amount of token X deposited
    /// @param amountY Amount of token Y deposited
    /// @param liquidity Amount of liquidity tokens minted
    /// @param to Recipient of liquidity tokens
    event Mint(address indexed sender, uint256 amountX, uint256 amountY, uint256 liquidity, address indexed to);

    /// @notice Emitted when liquidity is burned
    /// @param sender Address burning liquidity tokens
    /// @param amountX Amount of token X withdrawn
    /// @param amountY Amount of token Y withdrawn
    /// @param to Recipient of the withdrawn tokens
    event Burn(address indexed sender, uint256 amountX, uint256 amountY, address indexed to);

    /// @notice Emitted when a swap occurs
    /// @param sender Address initiating the swap
    /// @param amountInX Amount of token X sent in
    /// @param amountInY Amount of token Y sent in
    /// @param amountOutX Amount of token X sent out
    /// @param amountOutY Amount of token Y sent out
    /// @param to Recipient of the swapped tokens
    event Swap(
        address indexed sender,
        uint256 amountInX,
        uint256 amountInY,
        uint256 amountOutX,
        uint256 amountOutY,
        address indexed to
    );
}
