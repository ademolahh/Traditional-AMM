// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Test } from "forge-std/Test.sol";

import { Pair } from "src/Pair.sol";
import { PairFactory } from "src/PairFactory.sol";
import { Router } from "src/Router.sol";
import { IRouter } from "src/interfaces/IRouter.sol";

import { MockDai, MockWeth } from "test/mock/MockERC20.sol";

contract RouterHandler is Test {
    Router internal router;
    PairFactory internal factory;

    MockWeth internal weth;
    MockDai internal dai;

    address internal pair;

    address internal user1 = address(0xAAA1);
    address internal user2 = address(0xAAA2);

    constructor() {
        weth = new MockWeth();
        dai = new MockDai();
        factory = new PairFactory();
        router = new Router(address(factory));

        // Mint balances to users
        weth.mint(user1, 1_000e18);
        weth.mint(user2, 1_000e18);
        dai.mint(user1, 1_000_000e18);
        dai.mint(user2, 1_000_000e18);

        // Approve router
        vm.startPrank(user1);
        weth.approve(address(router), type(uint256).max);
        dai.approve(address(router), type(uint256).max);
        vm.stopPrank();

        vm.startPrank(user2);
        weth.approve(address(router), type(uint256).max);
        dai.approve(address(router), type(uint256).max);
        vm.stopPrank();

        // Bootstrap initial liquidity
        IRouter.AddLiquidityParam memory bootstrap = IRouter.AddLiquidityParam({
            tokenX: address(weth),
            tokenY: address(dai),
            amountXDesired: 10e18,
            amountYDesired: 20_000e18,
            amountXMin: 1,
            amountYMin: 1,
            to: user1,
            deadline: block.timestamp + 1
        });

        vm.startPrank(user1);
        router.addLiquidity(bootstrap);
        vm.stopPrank();

        pair = factory.getPair(address(weth), address(dai));
    }

    function addLiquidity(uint256 wethAmt, uint256 daiAmt, bool useUser1) public {
        wethAmt = bound(wethAmt, 1e15, 10e18);
        daiAmt = bound(daiAmt, 1e18, 100_000e18);

        address user = useUser1 ? user1 : user2;

        if (pair != address(0)) {
            (uint256 rX, uint256 rY) = Pair(pair).getReserves();
            if (rX > 0 && rY > 0) {
                daiAmt = (wethAmt * rY) / rX;
                if (daiAmt == 0) daiAmt = 1;
            }
        }

        IRouter.AddLiquidityParam memory p = IRouter.AddLiquidityParam({
            tokenX: address(weth),
            tokenY: address(dai),
            amountXDesired: wethAmt,
            amountYDesired: daiAmt,
            amountXMin: 1,
            amountYMin: 1,
            to: user,
            deadline: block.timestamp + 1
        });

        vm.startPrank(user);
        router.addLiquidity(p);
        vm.stopPrank();

        pair = factory.getPair(address(weth), address(dai));
    }

    function removeLiquidity(uint256 liq, bool useUser1) public {
        if (pair == address(0)) return;

        address user = useUser1 ? user1 : user2;
        uint256 bal = Pair(pair).balanceOf(user);
        if (bal == 0) return;

        liq = bound(liq, 1, bal);

        IRouter.RemoveLiquidityParam memory p = IRouter.RemoveLiquidityParam({
            tokenX: address(weth),
            tokenY: address(dai),
            liquidity: liq,
            amountXMin: 0,
            amountYMin: 0,
            to: user,
            deadline: block.timestamp + 1
        });

        vm.startPrank(user);
        router.removeLiquidity(p);
        vm.stopPrank();
    }

    function swapWethForDai(uint256 wethAmt, bool useUser1) public {
        if (pair == address(0)) return;
        (uint256 rX, uint256 rY) = Pair(pair).getReserves();
        if (rX == 0 || rY == 0) return;

        wethAmt = bound(wethAmt, 1e15, 5e18); // 0.001 - 5 WETH
        address user = useUser1 ? user1 : user2;

        if (wethAmt > rX / 2 && rX > 1) wethAmt = rX / 2;

        uint256 daiOut = router.getAmountYOut(wethAmt, rX, rY);
        if (daiOut == 0) return;

        IRouter.SwapParam memory sp = IRouter.SwapParam({
            pair: pair,
            amountIn: wethAmt,
            amountOutMin: 1,
            deadline: block.timestamp + 1,
            to: user,
            buy: false
        });

        vm.startPrank(user);
        router.swap(sp);
        vm.stopPrank();
    }

    function swapDaiForWeth(uint256 daiAmt, bool useUser1) public {
        if (pair == address(0)) return;
        (uint256 rX, uint256 rY) = Pair(pair).getReserves();
        if (rX == 0 || rY == 0) return;

        daiAmt = bound(daiAmt, 1e18, 50_000e18);
        address user = useUser1 ? user1 : user2;

        if (daiAmt > rY / 2 && rY > 1) daiAmt = rY / 2;

        uint256 wethOut = router.getAmountXOut(daiAmt, rX, rY);
        if (wethOut == 0) return;

        IRouter.SwapParam memory sp = IRouter.SwapParam({
            pair: pair,
            amountIn: daiAmt,
            amountOutMin: 1,
            deadline: block.timestamp + 1,
            to: user,
            buy: true
        });

        vm.startPrank(user);
        router.swap(sp);
        vm.stopPrank();
    }

    function getPair() external view returns (address) {
        return pair;
    }

    function getTokens() external view returns (address, address) {
        return (address(weth), address(dai));
    }

    function getRouter() external view returns (address) {
        return address(router);
    }
}
