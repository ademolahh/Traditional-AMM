//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { IPair, Pair } from "../../src/Pair.sol";

import { Test, console } from "forge-std/Test.sol";
import { IERC20 } from "forge-std/interfaces/IERC20.sol";

import { FixedPointMathLib } from "solady/utils/FixedPointMathLib.sol";
import { IPairFactory, PairFactory } from "src/PairFactory.sol";
import { IRouter, Router } from "src/Router.sol";

contract RouterTest is Test {
    using FixedPointMathLib for uint256;

    uint256 constant MINIMUM_LIQUIDITY = 10 ** 3;

    Router router;

    PairFactory factory;

    address constant WETH = 0xC02aaA39b223FE8D0A0e5C4F27eAD9083C756Cc2;
    address constant DAI = 0x6B175474E89094C44Da98b954EedeAC495271d0F;

    address constant MM_ONE = address(1);
    address constant MM_TWO = address(2);

    uint256 public constant INITIAL_BALANCE = 10_000_000 ether;

    string mainnetRpc = vm.envString("MAINNET_RPC");

    function setUp() public {
        uint256 fork = vm.createFork(mainnetRpc);
        vm.selectFork(fork);

        factory = new PairFactory();
        router = new Router(address(factory));

        deal(WETH, address(this), INITIAL_BALANCE);
        deal(DAI, address(this), INITIAL_BALANCE);

        deal(DAI, MM_ONE, INITIAL_BALANCE);

        IERC20(WETH).approve(address(router), type(uint256).max);
        IERC20(DAI).approve(address(router), type(uint256).max);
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

        assertEq(Pair(pair).name(), "");
        assertEq(Pair(pair).symbol(), "");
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

    function test_buyWETH() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        router.addLiquidity(param);

        address pair = _getPair();
        uint256 usdcAmount = 10_000e18;

        (uint256 reserveXBefore, uint256 reserveYBefore) = Pair(pair).getReserves();
        uint256 WETHAmount = router.getAmountXOut(usdcAmount, reserveXBefore, reserveYBefore);
        uint256 WETHAmountMin = WETHAmount - 5;

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: usdcAmount,
            amountOutMin: WETHAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: true
        });

        router.swap(swapParam);

        (uint256 reserveXAfter, uint256 reserveYAfter) = Pair(pair).getReserves();

        assertEq(reserveXBefore - WETHAmount, reserveXAfter);
        assertEq(reserveYBefore + usdcAmount, reserveYAfter);
    }

    function test_sellWETH() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        router.addLiquidity(param);

        address pair = _getPair();
        uint256 WETHAmount = 2e18;

        (uint256 reserveXBefore, uint256 reserveYBefore) = Pair(pair).getReserves();
        uint256 usdcAmount = router.getAmountYOut(WETHAmount, reserveXBefore, reserveYBefore);
        uint256 usdcAmountMin = usdcAmount - 5;

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: WETHAmount,
            amountOutMin: usdcAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: false
        });

        router.swap(swapParam);

        (uint256 reserveXAfter, uint256 reserveYAfter) = Pair(pair).getReserves();

        assertEq(reserveXBefore + WETHAmount, reserveXAfter);
        assertEq(reserveYBefore - usdcAmount, reserveYAfter);
    }

    function test_addLiquidityRevertsOnZeroLiquidityAndInvalidQuotes() public {
        IRouter.AddLiquidityParam memory param = IRouter.AddLiquidityParam({
            tokenX: WETH,
            tokenY: DAI,
            amountXDesired: MINIMUM_LIQUIDITY,
            amountYDesired: MINIMUM_LIQUIDITY,
            amountXMin: 1,
            amountYMin: 1,
            to: MM_ONE,
            deadline: block.timestamp + 1
        });

        vm.expectRevert(IPair.ZeroLiquidity.selector);
        router.addLiquidity(param);

        param = IRouter.AddLiquidityParam({
            tokenX: address(WETH),
            tokenY: address(DAI),
            amountXDesired: 5e18,
            amountYDesired: 20_000e18,
            amountXMin: 5e18 - 1,
            amountYMin: 20_000e18 - 1,
            to: MM_ONE,
            deadline: block.timestamp + 1
        });

        router.addLiquidity(param);

        param.amountYMin = param.amountYDesired + 1;

        address pair = _getPair();
        (uint256 reserveX, uint256 reserveY) = Pair(pair).getReserves();

        uint256 quoteY = Pair(pair).getQuote(param.amountXDesired, reserveX, reserveY);

        vm.expectRevert(abi.encodeWithSelector(IRouter.InsufficientQuoteY.selector, quoteY, param.amountYMin));
        router.addLiquidity(param);

        param.amountXDesired = param.amountXDesired * 2;
        param.amountXMin = param.amountXDesired + 1;

        uint256 quoteX = Pair(pair).getQuote(param.amountYDesired, reserveY, reserveX);

        vm.expectRevert(abi.encodeWithSelector(IRouter.InsufficientQuoteX.selector, quoteX, param.amountXMin));
        router.addLiquidity(param);
    }

    function test_frontRunCausesLiquidityRemovalRevert() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        (,, uint256 liqOne) = router.addLiquidity(param);

        param.amountXDesired = param.amountXDesired * 2;
        param.amountYDesired = param.amountYDesired * 2;
        param.to = MM_TWO;

        (,, uint256 liqTwo) = router.addLiquidity(param);

        address pair = _getPair();

        IRouter.RemoveLiquidityParam memory rParam = _initialRemoveLiquidityParam(MM_TWO, liqTwo);
        rParam.amountXMin = param.amountXDesired - 10 ** 6;
        rParam.amountYMin = param.amountYDesired - 10 ** 6;

        (uint256 reserveX, uint256 reserveY) = Pair(pair).getReserves();

        console.log("initial reserve %e %e", reserveX, reserveY);

        uint256 WETHAmount = 2e18;
        uint256 usdcAmount = router.getAmountYOut(WETHAmount, reserveX, reserveY);
        uint256 usdcAmountMin = usdcAmount - 5;

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: WETHAmount,
            amountOutMin: usdcAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: false
        });
        router.swap(swapParam);

        (reserveX, reserveY) = Pair(pair).getReserves();
        console.log("new reserve %e %e", reserveX, reserveY);

        uint256 expectedUsdc = rParam.liquidity.mulDiv(reserveY, Pair(pair).totalSupply());

        // mm two hold about 2/3
        // mm one hold about 1/3

        vm.startPrank(MM_TWO);
        Pair(pair).approve(address(router), type(uint256).max);

        vm.expectRevert(abi.encodeWithSelector(IRouter.InsufficientAmountY.selector, expectedUsdc, rParam.amountYMin));
        router.removeLiquidity(rParam);
        vm.stopPrank();

        usdcAmount = 10_000e18;
        WETHAmount = router.getAmountXOut(usdcAmount, reserveX, reserveY);
        uint256 WETHAmountMin = WETHAmount - 5;

        swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: usdcAmount,
            amountOutMin: WETHAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: true
        });
        router.swap(swapParam);

        IRouter.RemoveLiquidityParam memory rParamTwo = _initialRemoveLiquidityParam(MM_ONE, liqOne);
        (reserveX, reserveY) = Pair(pair).getReserves();

        vm.startPrank(MM_ONE);
        Pair(pair).approve(address(router), type(uint256).max);

        uint256 expectedWETH = rParamTwo.liquidity.mulDiv(reserveX, Pair(pair).totalSupply());

        vm.expectRevert(
            abi.encodeWithSelector(IRouter.InsufficientAmountX.selector, expectedWETH, rParamTwo.amountXMin)
        );
        router.removeLiquidity(rParamTwo);
        vm.stopPrank();
    }

    function test_swapFrontRun() public {
        IRouter.AddLiquidityParam memory param = _intialLiquidityParam(MM_ONE);
        router.addLiquidity(param);

        address pair = _getPair();

        IRouter.SwapParam memory swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: 0,
            amountOutMin: 0,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: true
        });

        vm.expectRevert(abi.encodeWithSelector(IPair.ZeroInput.selector, 0, 0));
        router.swap(swapParam);

        uint256 usdcAmount = 10_000e18;
        (uint256 reserveXBefore, uint256 reserveYBefore) = Pair(pair).getReserves();
        uint256 WETHAmount = router.getAmountXOut(usdcAmount, reserveXBefore, reserveYBefore);
        uint256 WETHAmountMin = WETHAmount - 5;

        swapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: usdcAmount,
            amountOutMin: WETHAmountMin,
            deadline: block.timestamp + 1,
            to: MM_ONE,
            buy: true
        });

        // front front

        IRouter.SwapParam memory frSwapParam = IRouter.SwapParam({
            pair: pair,
            amountIn: usdcAmount,
            amountOutMin: WETHAmountMin,
            deadline: block.timestamp + 1,
            to: address(this),
            buy: true
        });

        vm.warp(block.timestamp + 2);

        vm.expectRevert(abi.encodeWithSelector(IRouter.Expired.selector, block.timestamp, block.timestamp - 1));
        router.swap(frSwapParam);

        vm.warp(block.timestamp - 2);
        router.swap(frSwapParam);

        (uint256 reserveXAfter, uint256 reserveYAfter) = Pair(pair).getReserves();
        uint256 actualWETHAmount = router.getAmountXOut(usdcAmount, reserveXAfter, reserveYAfter);

        vm.startPrank(MM_ONE);

        IERC20(DAI).approve(address(router), type(uint256).max);

        vm.expectRevert(
            abi.encodeWithSelector(IRouter.InsufficientOutputAmount.selector, actualWETHAmount, WETHAmountMin)
        );
        router.swap(swapParam);
        vm.stopPrank();
    }

    function _initialRemoveLiquidityParam(address _to, uint256 _liquidity)
        internal
        view
        returns (IRouter.RemoveLiquidityParam memory)
    {
        return IRouter.RemoveLiquidityParam({
            tokenX: address(WETH),
            tokenY: address(DAI),
            liquidity: _liquidity,
            amountXMin: 5e18 - 10 ** 6,
            amountYMin: 20_000e18 - 10 ** 6,
            to: _to,
            deadline: block.timestamp + 1
        });
    }

    function _intialLiquidityParam(address _to) internal view returns (IRouter.AddLiquidityParam memory) {
        return IRouter.AddLiquidityParam({
            tokenX: address(WETH),
            tokenY: address(DAI),
            amountXDesired: 5e18,
            amountYDesired: 20_000e18,
            amountXMin: 5e18 - 5,
            amountYMin: 20_000e18 - 5,
            to: _to,
            deadline: block.timestamp + 1
        });
    }

    function _getPair() internal view returns (address) {
        return factory.getPair(address(WETH), address(DAI));
    }
}
