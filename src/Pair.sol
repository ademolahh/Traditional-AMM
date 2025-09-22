//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { IPair } from "./interfaces/IPair.sol";
import { IERC20 } from "forge-std/interfaces/IERC20.sol";
import { ERC20 } from "solady/tokens/ERC20.sol";
import { FixedPointMathLib } from "solady/utils/FixedPointMathLib.sol";

import { ReentrancyGuard } from "solady/utils/ReentrancyGuard.sol";
import { SafeTransferLib } from "solady/utils/SafeTransferLib.sol";

// reserve of token 0 and 1
// import erc20
// note tokens are sent to the pool via the Router
// the token includes token0, token1 and liquidity token
contract Pair is IPair, ERC20, ReentrancyGuard {
    using FixedPointMathLib for uint256;
    using SafeTransferLib for address;

    uint256 private reserveX;
    uint256 private reserveY;

    uint256 public constant MINIMUM_LIQUIDITY = 10 ** 3;
    uint256 public constant BASIS_POINT = 1000;
    uint256 public constant FEE = 3; // 0.03%

    address private immutable TOKEN_X;
    address private immutable TOKEN_Y;

    constructor(address _tokenX, address _tokenY) {
        TOKEN_X = _tokenX;
        TOKEN_Y = _tokenY;
    }

    // this function is called via a router
    // the token must be sent to this contract before calling this function
    // it is meant to be in the same transaction
    function mint(address _to) public nonReentrant returns (uint256) {
        // sends token to the contract
        // update the balance to the latest amount of token transfered

        uint256 balanceX = IERC20(TOKEN_X).balanceOf(address(this));
        uint256 balanceY = IERC20(TOKEN_Y).balanceOf(address(this));

        uint256 amountX = balanceX - reserveX;
        uint256 amountY = balanceY - reserveY;

        uint256 liquidity;
        uint256 ts = totalSupply();

        if (ts == 0) {
            liquidity = amountX.mulSqrt(amountY) - MINIMUM_LIQUIDITY;
            _mint(address(0), MINIMUM_LIQUIDITY);
        } else {
            uint256 liqX = amountX.mulDiv(ts, reserveX);
            uint256 liqY = amountY.mulDiv(ts, reserveY);

            liquidity = liqX.min(liqY);
        }

        if (liquidity == 0) revert ZeroLiquidity();

        _mint(_to, liquidity);

        reserveX = balanceX;
        reserveY = balanceY;

        return liquidity;
    }

    function burn(address _to) public nonReentrant returns (uint256, uint256) {
        // liquidity is sent to the contract in same transaction
        uint256 liquidity = balanceOf(address(this));
        // calculate return x, y

        uint256 balanceX = IERC20(TOKEN_X).balanceOf(address(this));
        uint256 balanceY = IERC20(TOKEN_Y).balanceOf(address(this));

        uint256 ts = totalSupply();

        uint256 amountX = liquidity.mulDiv(balanceX, ts);
        uint256 amountY = liquidity.mulDiv(balanceY, ts);

        if (amountX == 0 || amountY == 0) revert ZeroAmounts(amountX, amountY);
        // burn
        _burn(address(this), liquidity);

        // transfer
        TOKEN_X.safeTransfer(_to, amountX);
        TOKEN_Y.safeTransfer(_to, amountY);

        balanceX = IERC20(TOKEN_X).balanceOf(address(this));
        balanceY = IERC20(TOKEN_Y).balanceOf(address(this));

        // updates the reserve balance
        reserveX = balanceX;
        reserveY = balanceY;

        return (amountX, amountY);
    }

    function swap(uint256 _amountOutX, uint256 _amountOutY, address _to) public nonReentrant {
        if (_amountOutX == 0 && _amountOutY == 0) revert ZeroInput(_amountOutX, _amountOutY);
        (uint256 rX, uint256 rY) = (reserveX, reserveY);
        if (_amountOutX > rX || _amountOutY > rY) revert InsufficientReserves(_amountOutX, _amountOutY, rX, rY);

        // we need the latest balance of the contract

        // transfer token
        if (_amountOutX > 0) TOKEN_X.safeTransfer(_to, _amountOutX);
        if (_amountOutY > 0) TOKEN_Y.safeTransfer(_to, _amountOutY);

        uint256 balanceX = IERC20(TOKEN_X).balanceOf(address(this));
        uint256 balanceY = IERC20(TOKEN_Y).balanceOf(address(this));

        // E.g
        // buy
        // reserve - 1000
        // out - 200
        // reserve - out = 800

        // sell
        // reserve - 1000
        // out - 0
        // reserve - out = 1000

        uint256 amountInX = balanceX > (rX - _amountOutX) ? balanceX - (rX - _amountOutX) : 0;
        uint256 amountInY = balanceY > (rY - _amountOutY) ? balanceY - (rY - _amountOutY) : 0;

        if (amountInX == 0 && amountInY == 0) revert ZeroInput(amountInX, amountInY);

        // newBal = balanceX - 0.03 * amountInX
        // 1000 * new bal = 1000 * balanceX - 3 * amountInX
        uint256 balanceXAfterFee = balanceX * BASIS_POINT - amountInX * FEE; // this is in times 1000
        uint256 balanceYAfterFee = balanceY * BASIS_POINT - amountInY * FEE; // this is in times 1000

        // check invaraint(after fee)
        if (balanceXAfterFee * balanceYAfterFee < rX * rY * BASIS_POINT ** 2) {
            revert InvariantCheckFailed(rX * rY * BASIS_POINT ** 2, balanceXAfterFee * balanceYAfterFee);
        }

        // update balance
        reserveX = balanceX;
        reserveY = balanceY;
    }

    function getReserves() external view returns (uint256, uint256) {
        return (reserveX, reserveY);
    }

    function getQuote(uint256 _amountIn, uint256 _reserveIn, uint256 _reserveOut) external pure returns (uint256) {
        return _amountIn.mulDiv(_reserveOut, _reserveIn);
    }

    function getTokenX() public view returns (address) {
        return TOKEN_X;
    }

    function getTokenY() public view returns (address) {
        return TOKEN_Y;
    }

    function name() public view override returns (string memory) { }

    function symbol() public view override returns (string memory) { }
}
