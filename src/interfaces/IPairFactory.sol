//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

interface IPairFactory {
    error IdenticalTokens();
    error TokenAlreadyExists();
    error InvalidToken(address tokenX, address tokenY);

    function createPair(address _tokenX, address _tokenY) external returns (address);

    function getPair(address _tokenX, address _tokenY) external view returns (address);

    event PairCreated(address indexed tokenZero, address indexed tokenOne, address indexed pair);
}
