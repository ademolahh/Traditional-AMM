//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Pair } from "../../src/Pair.sol";
import { MockUsdc, MockWeth } from "../mock/MockERC20.sol";
import { Test, console } from "forge-std/Test.sol";

import { FixedPointMathLib } from "solady/utils/FixedPointMathLib.sol";
import { IPairFactory, PairFactory } from "src/PairFactory.sol";
import { IRouter, Router } from "src/Router.sol";

contract RouterTest is Test {
    using FixedPointMathLib for uint256;

    Router router;

    PairFactory factory;

    MockWeth tokenX;
    MockUsdc tokenY;

    address constant MM_ONE = address(1);
    address constant MM_TWO = address(2);

    function setUp() public {
        factory = new PairFactory();
        router = new Router(address(factory));

        tokenX = new MockWeth();
        tokenY = new MockUsdc();

        tokenX.approve(address(router), type(uint256).max);
        tokenY.approve(address(router), type(uint256).max);
    }

    function test_addInitialLiquidity() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);

        (uint256 amountX, uint256 amountY,) = router.addLiquidity(param);

        address pair = _getPair();
        (uint256 reserveX, uint256 reserveY) = Pair(pair).getReserves();

        uint256 bal = Pair(pair).balanceOf(MM_ONE);
        assertEq(reserveX, amountX);
        assertEq(reserveY, amountY);
        assertEq(bal, amountX.mulSqrt(amountY) - Pair(pair).MINIMUM_LIQUIDITY());
        assertEq(bal + Pair(pair).MINIMUM_LIQUIDITY(), Pair(pair).totalSupply());
    }

    function test_addLiquidity() public {
        IRouter.AddLiquidityParam memory paramOne = _intialLiquidityParam(MM_ONE);

        (uint256 amountXOne, uint256 amountYOne, uint256 liqOne) = router.addLiquidity(paramOne);

        IRouter.AddLiquidityParam memory paramTwo = _intialLiquidityParam(MM_TWO);

        (uint256 amountXTwo, uint256 amountYTwo, uint256 liqTwo) = router.addLiquidity(paramTwo);

        address pair = _getPair();

        uint256 balanceOfMmOne = Pair(pair).balanceOf(MM_ONE);
        uint256 balanceOfMmTwo = Pair(pair).balanceOf(MM_TWO);

        (uint256 reserveX, uint256 reserveY) = Pair(pair).getReserves();

        assertEq(reserveX, amountXOne + amountXTwo);
        assertEq(reserveY, amountYOne + amountYTwo);
        assertEq(balanceOfMmOne, liqOne);
        assertEq(balanceOfMmTwo, liqTwo);
        assertEq(balanceOfMmOne + balanceOfMmTwo + Pair(pair).MINIMUM_LIQUIDITY(), Pair(pair).totalSupply());
    }

    function test_removeInitialLiquidity() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);

        (,, uint256 liquidity) = router.addLiquidity(param);

        vm.roll(block.number + 1);

        address pair = _getPair();

        IRouter.RemoveLiquidityParam memory removeLiqParam = _initialRemoveLiquidityParam(MM_ONE, liquidity);

        vm.startPrank(MM_ONE);
        Pair(pair).approve(address(router), type(uint256).max);

        router.removeLiquidity(removeLiqParam);
        vm.stopPrank();

        assertEq(Pair(pair).totalSupply(), Pair(pair).MINIMUM_LIQUIDITY());
    }

    function test_removeLiquidity() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);

        (,, uint256 liquidityOne) = router.addLiquidity(param);

        param.amountXMin = 2.5e18 - 10 ** 6;
        param.amountYMin = 10_000e18 - 10 ** 6;
        param.to = MM_TWO;

        (,, uint256 liquidityTwo) = router.addLiquidity(param);

        IRouter.RemoveLiquidityParam memory removeLiqParam = _initialRemoveLiquidityParam(MM_ONE, liquidityOne);
        address pair = _getPair();

        vm.startPrank(MM_ONE);
        Pair(pair).approve(address(router), type(uint256).max);

        router.removeLiquidity(removeLiqParam);
        vm.stopPrank();

        removeLiqParam.liquidity = liquidityTwo;
        removeLiqParam.amountXMin = param.amountXMin - 10 ** 6;
        removeLiqParam.amountYMin = param.amountYMin - 10 ** 6;
        removeLiqParam.to = MM_TWO;
        vm.startPrank(MM_TWO);
        Pair(pair).approve(address(router), type(uint256).max);

        router.removeLiquidity(removeLiqParam);
        vm.stopPrank();

        assertEq(Pair(pair).totalSupply(), Pair(pair).MINIMUM_LIQUIDITY());
    }

    function test_buyWeth() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        router.addLiquidity(param);

        address pair = _getPair();
        uint256 usdcAmount = 10_000e18;

        (uint256 reserveXBefore, uint256 reserveYBefore) = Pair(pair).getReserves();
        uint256 wethAmount = router.getAmountXOut(usdcAmount, reserveXBefore, reserveYBefore);
        uint256 wethAmountMin = wethAmount - 5;

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: usdcAmount,
            amountOutMin: wethAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: true
        });

        router.swap(swapParam);

        (uint256 reserveXAfter, uint256 reserveYAfter) = Pair(pair).getReserves();

        assertEq(reserveXBefore - wethAmount, reserveXAfter);
        assertEq(reserveYBefore + usdcAmount, reserveYAfter);
    }

    function test_sellWeth() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        router.addLiquidity(param);

        address pair = _getPair();
        uint256 wethAmount = 2e18;

        (uint256 reserveXBefore, uint256 reserveYBefore) = Pair(pair).getReserves();
        uint256 usdcAmount = router.getAmountYOut(wethAmount, reserveXBefore, reserveYBefore);
        uint256 usdcAmountMin = usdcAmount - 5;

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: wethAmount,
            amountOutMin: usdcAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: false
        });

        router.swap(swapParam);

        (uint256 reserveXAfter, uint256 reserveYAfter) = Pair(pair).getReserves();

        assertEq(reserveXBefore + wethAmount, reserveXAfter);
        assertEq(reserveYBefore - usdcAmount, reserveYAfter);
    }

    function _initialRemoveLiquidityParam(address _to, uint256 _liquidity)
        internal
        view
        returns (IRouter.RemoveLiquidityParam memory)
    {
        return IRouter.RemoveLiquidityParam({
            tokenX: address(tokenX),
            tokenY: address(tokenY),
            liquidity: _liquidity,
            amountXMin: 5e18 - 10 ** 6,
            amountYMin: 20_000e18 - 10 ** 6,
            to: _to,
            deadline: block.timestamp + 1
        });
    }

    function _intialLiquidityParam(address _to) internal view returns (IRouter.AddLiquidityParam memory) {
        return IRouter.AddLiquidityParam({
            tokenX: address(tokenX),
            tokenY: address(tokenY),
            amountXDesired: 5e18,
            amountYDesired: 20_000e18,
            amountXMin: 5e18 - 5,
            amountYMin: 20_000e18 - 5,
            to: _to,
            deadline: block.timestamp + 1
        });
    }

    function _getPair() internal view returns (address) {
        return factory.getPair(address(tokenX), address(tokenY));
    }
}
