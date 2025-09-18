//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

// reserve of token 0 and 1
// import erc20
// note tokens are sent to the pool via the Router
// the token includes token0, token1 and liquidity token
contract Pool {
    uint256 private reserveX;
    uint256 private reserveY;

    address private immutable TOKEN_X;
    address private immutable TOKEN_Y;

    constructor(address _tokenX, address _tokenY) {
        TOKEN_X = _tokenX;
        TOKEN_Y = _tokenY;
    }
}
