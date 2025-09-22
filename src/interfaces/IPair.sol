//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

interface IPair {
    function getTokenX() external view returns (address);

    function getTokenY() external view returns (address);

    function mint(address _to) external returns (uint256);

    function burn(address _to) external returns (uint256, uint256);

    function getReserves() external view returns (uint256, uint256);

    function swap(uint256 _amountOutX, uint256 _amountOutY, address _to) external;

    function getQuote(uint256 _amountIn, uint256 _reserveIn, uint256 _reserveOut) external pure returns (uint256);
}
