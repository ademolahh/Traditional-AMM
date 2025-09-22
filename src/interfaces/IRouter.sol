//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

interface IRouter {
    error InsufficientLiquidity();
    error InsufficientInputAmount();
    error InsufficientAmount();
    error InsufficientQuoteX(uint256 quoteX, uint256 minRequired);
    error InsufficientQuoteY(uint256 quoteY, uint256 minRequired);
    error InsufficientAmountX(uint256 amountX, uint256 minRequired);
    error InsufficientAmountY(uint256 amountY, uint256 minRequired);
    error InsufficientOutputAmount(uint256 amount, uint256 minRequired);
    error Expired(uint256 current, uint256 deadline);
    // error InsufficientOutputAmount();

    struct AddLiquidityParam {
        address tokenX;
        address tokenY;
        uint256 amountXDesired;
        uint256 amountYDesired;
        uint256 amountXMin;
        uint256 amountYMin;
        address to;
        uint256 deadline;
    }

    struct RemoveLiquidityParam {
        address tokenX;
        address tokenY;
        uint256 liquidity;
        uint256 amountXMin;
        uint256 amountYMin;
        address to;
        uint256 deadline;
    }

    struct SwapParam {
        address pair;
        uint256 amountIn;
        uint256 amountOutMin;
        uint256 deadline;
        address to;
        bool buy;
    }
}
