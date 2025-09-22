// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// @title IRouter
/// @notice Interface for the AMM Router contract
/// @dev Handles liquidity management (add/remove) and token swaps
interface IRouter {
    // -------------------- ERRORS --------------------

    /// @dev Reverts when there is not enough liquidity in the pool
    error InsufficientLiquidity();

    /// @dev Reverts when the provided input amount is zero
    error InsufficientInputAmount();

    /// @dev Reverts when the provided output amount is zero
    error InsufficientAmount();

    /// @dev Reverts when the quoted X amount is less than the minimum required
    /// @param quoteX The quoted tokenX amount
    /// @param minRequired The minimum required amount of tokenX
    error InsufficientQuoteX(uint256 quoteX, uint256 minRequired);

    /// @dev Reverts when the quoted Y amount is less than the minimum required
    /// @param quoteY The quoted tokenY amount
    /// @param minRequired The minimum required amount of tokenY
    error InsufficientQuoteY(uint256 quoteY, uint256 minRequired);

    /// @dev Reverts when the withdrawn tokenX amount is less than the minimum required
    /// @param amountX The actual withdrawn tokenX amount
    /// @param minRequired The minimum required amount of tokenX
    error InsufficientAmountX(uint256 amountX, uint256 minRequired);

    /// @dev Reverts when the withdrawn tokenY amount is less than the minimum required
    /// @param amountY The actual withdrawn tokenY amount
    /// @param minRequired The minimum required amount of tokenY
    error InsufficientAmountY(uint256 amountY, uint256 minRequired);

    /// @dev Reverts when the actual output amount is less than the minimum required
    /// @param amount The actual output amount
    /// @param minRequired The minimum required output amount
    error InsufficientOutputAmount(uint256 amount, uint256 minRequired);

    /// @dev Reverts when a transaction has passed its deadline
    /// @param current The current block timestamp
    /// @param deadline The transaction deadline
    error Expired(uint256 current, uint256 deadline);

    // -------------------- STRUCTS --------------------

    /// @notice Parameters for adding liquidity to a pool
    struct AddLiquidityParam {
        /// @notice Address of token X
        address tokenX;
        /// @notice Address of token Y
        address tokenY;
        /// @notice Desired amount of token X to add
        uint256 amountXDesired;
        /// @notice Desired amount of token Y to add
        uint256 amountYDesired;
        /// @notice Minimum acceptable amount of token X (slippage protection)
        uint256 amountXMin;
        /// @notice Minimum acceptable amount of token Y (slippage protection)
        uint256 amountYMin;
        /// @notice Recipient of liquidity tokens
        address to;
        /// @notice Timestamp after which the transaction will revert
        uint256 deadline;
    }

    /// @notice Parameters for removing liquidity from a pool
    struct RemoveLiquidityParam {
        /// @notice Address of token X
        address tokenX;
        /// @notice Address of token Y
        address tokenY;
        /// @notice Amount of liquidity tokens to burn
        uint256 liquidity;
        /// @notice Minimum acceptable amount of token X received
        uint256 amountXMin;
        /// @notice Minimum acceptable amount of token Y received
        uint256 amountYMin;
        /// @notice Recipient of the withdrawn tokens
        address to;
        /// @notice Timestamp after which the transaction will revert
        uint256 deadline;
    }

    /// @notice Parameters for executing a token swap
    struct SwapParam {
        /// @notice Address of the Pair contract
        address pair;
        /// @notice Amount of input tokens to swap
        uint256 amountIn;
        /// @notice Minimum acceptable amount of output tokens received (slippage protection)
        uint256 amountOutMin;
        /// @notice Timestamp after which the transaction will revert
        uint256 deadline;
        /// @notice Recipient of the swapped tokens
        address to;
        /// @notice Swap direction: true for buying token X with token Y, false for selling token X for token Y
        bool buy;
    }

    // -------------------- EXTERNAL FUNCTIONS --------------------

    /**
     * @notice Adds liquidity to a token pair
     * @dev Transfers tokens from the caller to the Pair contract, mints liquidity tokens,
     *      and returns the actual amounts used plus liquidity minted.
     * @param param Struct containing token addresses, desired/min amounts, recipient, and deadline
     * @return The actual amount of tokenX added
     * @return The actual amount of tokenY added
     * @return The amount of liquidity tokens minted to `param.to`
     */
    function addLiquidity(AddLiquidityParam memory param) external returns (uint256, uint256, uint256);

    /**
     * @notice Removes liquidity from a token pair
     * @dev Burns liquidity tokens and transfers underlying token amounts to the recipient.
     *      Reverts if received amounts are below `amountXMin` or `amountYMin`.
     * @param param Struct containing token addresses, liquidity to remove, min amounts, recipient, and deadline
     */
    function removeLiquidity(RemoveLiquidityParam memory param) external;

    /**
     * @notice Swaps one token for another within a pair
     * @dev Executes a swap of `amountIn` tokens for the opposite token in the pair.
     *      Direction is determined by `param.buy`.
     * @param param Struct containing pair address, input amount, min output amount, recipient, deadline, and buy/sell flag
     * @return The actual amount of output tokens received
     */
    function swap(SwapParam memory param) external returns (uint256);

    /**
     * @notice Calculates how much tokenX will be received when selling tokenY
     * @dev Uses the constant product formula adjusted for fees.
     * @param _amountY Amount of tokenY being sold
     * @param _reserveX Current reserve of tokenX
     * @param _reserveY Current reserve of tokenY
     * @return The estimated amount of tokenX received
     */
    function getAmountXOut(uint256 _amountY, uint256 _reserveX, uint256 _reserveY) external pure returns (uint256);

    /**
     * @notice Calculates how much tokenY will be received when selling tokenX
     * @dev Uses the constant product formula adjusted for fees.
     * @param _amountX Amount of tokenX being sold
     * @param _reserveX Current reserve of tokenX
     * @param _reserveY Current reserve of tokenY
     * @return The estimated amount of tokenY received
     */
    function getAmountYOut(uint256 _amountX, uint256 _reserveX, uint256 _reserveY) external pure returns (uint256);

    // -------------------- EVENTS --------------------

    /// @notice Emitted when liquidity is added to a pair
    /// @param pair Address of the Pair contract
    /// @param provider Address of the liquidity provider
    /// @param amountX Amount of tokenX added
    /// @param amountY Amount of tokenY added
    /// @param liquidity Amount of liquidity tokens minted
    event LiquidityAdded(
        address indexed pair, address indexed provider, uint256 amountX, uint256 amountY, uint256 liquidity
    );

    /// @notice Emitted when liquidity is removed from a pair
    /// @param pair Address of the Pair contract
    /// @param provider Address of the liquidity remover
    /// @param amountX Amount of tokenX withdrawn
    /// @param amountY Amount of tokenY withdrawn
    /// @param liquidity Amount of liquidity tokens burned
    event LiquidityRemoved(
        address indexed pair, address indexed provider, uint256 amountX, uint256 amountY, uint256 liquidity
    );

    /// @notice Emitted when a swap is executed
    /// @param pair Address of the Pair contract
    /// @param trader Address of the trader
    /// @param amountIn Amount of input token provided
    /// @param amountOut Amount of output token received
    /// @param buy True if buying tokenX with tokenY, false if selling tokenX for tokenY
    event SwapExecuted(address indexed pair, address indexed trader, uint256 amountIn, uint256 amountOut, bool buy);
}
