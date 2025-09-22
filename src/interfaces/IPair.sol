//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

interface IPair {
    /// @dev Minting failed because liquidity calculated is zero
    error ZeroLiquidity();

    /// @dev Burning failed because one of the amounts is zero
    error ZeroAmounts(uint256 amountX, uint256 amountY);

    /// @dev Swap failed: both output amounts are zero
    error ZeroOutput();

    /// @dev Swap failed: output exceeds reserves
    error InsufficientReserves(uint256 requestedOutX, uint256 requestedOutY, uint256 reserveX, uint256 reserveY);

    /// @dev Swap failed: no input tokens detected
    error ZeroInput(uint256 amountInX, uint256 amountInY);

    /// @dev Invariant check failed (K after fee is less than expected)
    error InvariantCheckFailed(uint256 leftSide, uint256 rightSide);

    function getTokenX() external view returns (address);

    function getTokenY() external view returns (address);

    function mint(address _to) external returns (uint256);

    function burn(address _to) external returns (uint256, uint256);

    function getReserves() external view returns (uint256, uint256);

    function swap(uint256 _amountOutX, uint256 _amountOutY, address _to) external;

    function getQuote(uint256 _amountIn, uint256 _reserveIn, uint256 _reserveOut) external pure returns (uint256);
}
