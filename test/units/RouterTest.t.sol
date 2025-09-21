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
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam();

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
        IRouter.AddLiquidityParam memory paramOne = _intialLiquidityParam();

        (uint256 amountXOne, uint256 amountYOne, uint256 liqOne) = router.addLiquidity(paramOne);

        IRouter.AddLiquidityParam memory paramTwo = IRouter.AddLiquidityParam({
            tokenX: address(tokenX),
            tokenY: address(tokenY),
            amountXDesired: 5e18,
            amountYDesired: 20_000e18,
            amountXMin: 5e18 - 5,
            amountYMin: 20_000e18 - 5,
            to: MM_TWO,
            deadline: block.timestamp + 1
        });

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
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam();

        (,, uint256 liquidity) = router.addLiquidity(param);

        vm.roll(block.number + 1);

        address pair = _getPair();

        IRouter.RemoveLiquidityParam memory removeLiqParam = IRouter.RemoveLiquidityParam({
            tokenX: address(tokenX),
            tokenY: address(tokenY),
            liquidity: liquidity,
            amountXMin: param.amountXMin - 10 ** 6,
            amountYMin: param.amountYMin - 10 ** 6,
            to: MM_ONE,
            deadline: block.timestamp + 1
        });

        vm.startPrank(MM_ONE);
        Pair(pair).approve(address(router), type(uint256).max);

        router.removeLiquidity(removeLiqParam);
        vm.stopPrank();

        assertEq(Pair(pair).totalSupply(), Pair(pair).MINIMUM_LIQUIDITY());
    }

    function _intialLiquidityParam() internal view returns (IRouter.AddLiquidityParam memory) {
        return IRouter.AddLiquidityParam({
            tokenX: address(tokenX),
            tokenY: address(tokenY),
            amountXDesired: 5e18,
            amountYDesired: 20_000e18,
            amountXMin: 5e18 - 5,
            amountYMin: 20_000e18 - 5,
            to: MM_ONE,
            deadline: block.timestamp + 1
        });
    }

    function _getPair() internal view returns (address) {
        return factory.getPair(address(tokenX), address(tokenY));
    }
}
