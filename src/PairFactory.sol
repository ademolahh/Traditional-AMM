//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Pair } from "./Pair.sol";

import { IPairFactory } from "./interfaces/IPairFactory.sol";
import { CREATE3 } from "solady/utils/CREATE3.sol";

contract PairFactory is IPairFactory {
    mapping(bytes32 id => address pairAddress) private pair;

    /// @inheritdoc IPairFactory
    function createPair(address _tokenX, address _tokenY) public returns (address) {
        if (_tokenX == _tokenY) revert IdenticalTokens();
        if (_tokenX == address(0) || _tokenY == address(0)) revert InvalidToken(_tokenX, _tokenY);
        (address tokenZero, address tokenOne) = _sort(_tokenX, _tokenY);
        bytes32 id = keccak256(abi.encode(tokenZero, tokenOne));
        if (pair[id] != address(0)) revert TokenAlreadyExists();

        bytes memory constructorArgs = abi.encode(_tokenX, _tokenY);
        bytes memory initCode = abi.encodePacked(type(Pair).creationCode, constructorArgs);
        bytes32 salt = keccak256(constructorArgs);

        address pairAddress = CREATE3.deployDeterministic(initCode, salt);
        pair[id] = pairAddress;

        emit PairCreated(tokenZero, tokenOne, pairAddress);
        return pairAddress;
    }

    /// @inheritdoc IPairFactory
    function getPair(address _tokenX, address _tokenY) public view returns (address) {
        (address tokenZero, address tokenOne) = _sort(_tokenX, _tokenY);
        bytes32 id = keccak256(abi.encode(tokenZero, tokenOne));
        return pair[id];
    }

    /// @notice Returns the token addresses in ascending order
    /// @dev Ensures consistent ordering of token pairs by always sorting them by address
    /// @param _tokenX The first token address
    /// @param _tokenY The second token address
    /// @return  The smaller (sorted) token address
    /// @return  The larger (sorted) token address
    function _sort(address _tokenX, address _tokenY) internal pure returns (address, address) {
        return _tokenX < _tokenY ? (_tokenX, _tokenY) : (_tokenY, _tokenX);
    }
}
