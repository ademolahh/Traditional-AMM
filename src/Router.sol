//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { IPair } from "./interfaces/IPair.sol";
import { IPairFactory } from "./interfaces/IPairFactory.sol";
import { console } from "forge-std/console.sol";

import { IRouter } from "./interfaces/IRouter.sol";
import { FixedPointMathLib } from "solady/utils/FixedPointMathLib.sol";
import { SafeTransferLib } from "solady/utils/SafeTransferLib.sol";

contract Router is IRouter {
    using FixedPointMathLib for uint256;
    using SafeTransferLib for address;

    uint256 public constant FEE_FACTOR = 997;
    uint256 public constant BASIS_POINT = 1000;

    address public immutable FACTORY;

    modifier timePassed(uint256 time) {
        _deadline(time);
        _;
    }

    constructor(address _factory) {
        FACTORY = _factory;
    }

    /// @inheritdoc IRouter
    function addLiquidity(AddLiquidityParam memory param)
        public
        timePassed(param.deadline)
        returns (uint256, uint256, uint256)
    {
        address pair = IPairFactory(FACTORY).getPair(param.tokenX, param.tokenY);
        if (pair == address(0)) {
            pair = IPairFactory(FACTORY).createPair(param.tokenX, param.tokenY);
        }

        uint256 amountX;
        uint256 amountY;
        (uint256 reserveX, uint256 reserveY) = IPair(pair).getReserves();

        if (reserveX == 0 && reserveY == 0) {
            amountX = param.amountXDesired;
            amountY = param.amountYDesired;
        } else {
            // case 1:
            // current x - 5000 y - 1000 => 5:1
            // new x - 5000 => y = 5000 / 5000 * 1000  = 1000
            // i.e new x - 5000 y = 1000
            // expecting y = 1000
            // yes! thats the case
            // we need 10000 : 2000 = 5 : 1
            // quoteY = amountXDesired * reserveY / reserveX
            uint256 quoteY = IPair(pair).getQuote(param.amountXDesired, reserveX, reserveY);
            if (quoteY <= param.amountYDesired) {
                if (quoteY < param.amountYMin) revert InsufficientQuoteY(quoteY, param.amountYMin);
                amountX = param.amountXDesired;
                amountY = quoteY;
            }
            // case 2:
            // current x - 5000 y - 1000 => 5:1
            // new x - 5000 => y = 5000 / 5000 * 1000  = 1000
            // i.e new x - 5000 y = 1000
            // expecting y = 1500
            // no! thats the case
            // we need 10000 : 2000 = 5 : 1
            // but 10000 : 2500 = 4 : 1

            // now we check the other
            // current x - 5000 y - 1000 => 5:1
            // y - 1500 => x = 1500 / 1000 * 5000 = 7500
            // i.e new ratio = 12500 : 2500 = 5 : 1
            else {
                // quoteX = amountYDesired *  reserveX / reserveY
                uint256 quoteX = IPair(pair).getQuote(param.amountYDesired, reserveY, reserveX);
                if (quoteX < param.amountXMin) revert InsufficientQuoteX(quoteX, param.amountXMin);
                amountX = quoteX;
                amountY = param.amountYDesired;
            }
        }

        param.tokenX.safeTransferFrom(msg.sender, pair, amountX);
        param.tokenY.safeTransferFrom(msg.sender, pair, amountY);

        uint256 liquidity = IPair(pair).mint(param.to);

        emit LiquidityAdded(pair, msg.sender, amountX, amountY, liquidity);

        return (amountX, amountY, liquidity);
    }

    /// @inheritdoc IRouter
    function removeLiquidity(RemoveLiquidityParam memory param) external timePassed(param.deadline) {
        address pair = IPairFactory(FACTORY).getPair(param.tokenX, param.tokenY);

        pair.safeTransferFrom(msg.sender, pair, param.liquidity);

        (uint256 amountX, uint256 amountY) = IPair(pair).burn(param.to);

        if (param.amountXMin > amountX) revert InsufficientAmountX(amountX, param.amountXMin);
        if (param.amountYMin > amountY) revert InsufficientAmountY(amountY, param.amountYMin);

        emit LiquidityRemoved(pair, msg.sender, amountX, amountY, param.liquidity);
    }

    // swap here is simple. i.e from one token to another. ETH -> USDC, USDC -> ETH

    /// @inheritdoc IRouter
    function swap(SwapParam memory param) public timePassed(param.deadline) returns (uint256) {
        (uint256 reserveX, uint256 reserveY) = IPair(param.pair).getReserves();

        uint256 amountOut;

        if (param.buy) {
            amountOut = getAmountXOut(param.amountIn, reserveX, reserveY);

            IPair(param.pair).getTokenY().safeTransferFrom(msg.sender, param.pair, param.amountIn);
            IPair(param.pair).swap(amountOut, 0, param.to);
        } else {
            amountOut = getAmountYOut(param.amountIn, reserveX, reserveY);

            IPair(param.pair).getTokenX().safeTransferFrom(msg.sender, param.pair, param.amountIn);
            IPair(param.pair).swap(0, amountOut, param.to);
        }

        if (amountOut < param.amountOutMin) revert InsufficientOutputAmount(amountOut, param.amountOutMin);

        emit SwapExecuted(param.pair, msg.sender, param.amountIn, amountOut, param.buy);

        return amountOut;
    }

    /// @inheritdoc IRouter
    function getAmountXOut(uint256 _amountY, uint256 _reserveX, uint256 _reserveY) public pure returns (uint256) {
        uint256 amountWithFee = FEE_FACTOR * _amountY;
        uint256 numerator = amountWithFee * _reserveX;
        uint256 denominator = BASIS_POINT * _reserveY + amountWithFee;
        return numerator / denominator;
    }

    /// @inheritdoc IRouter
    function getAmountYOut(uint256 _amountX, uint256 _reserveX, uint256 _reserveY) public pure returns (uint256) {
        uint256 amountWithFee = FEE_FACTOR * _amountX;
        uint256 numerator = amountWithFee * _reserveY;
        uint256 denominator = BASIS_POINT * _reserveX + amountWithFee;
        return numerator / denominator;
    }

    function _deadline(uint256 time) internal view {
        if (block.timestamp > time) revert Expired(block.timestamp, time);
    }
}
