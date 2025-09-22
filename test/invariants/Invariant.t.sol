// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { RouterHandler } from "./RouterHandler.t.sol";
import { Test } from "forge-std/Test.sol";

import { IERC20 } from "forge-std/interfaces/IERC20.sol";
import { Pair } from "src/Pair.sol";

contract RouterInvariant is Test {
    RouterHandler internal handler;

    function setUp() public {
        handler = new RouterHandler();

        targetContract(address(handler));

        bytes4[] memory selectors = new bytes4[](4);
        selectors[0] = handler.addLiquidity.selector;
        selectors[1] = handler.removeLiquidity.selector;
        selectors[2] = handler.swapWethForDai.selector;
        selectors[3] = handler.swapDaiForWeth.selector;
        targetSelector(FuzzSelector({ addr: address(handler), selectors: selectors }));
    }

    function invariant_ReservesMatchBalances() public view {
        address pair = handler.getPair();
        if (pair == address(0)) return;

        (address tokenX, address tokenY) = handler.getTokens();

        (uint256 rx, uint256 ry) = Pair(pair).getReserves();
        uint256 bx = IERC20(tokenX).balanceOf(pair);
        uint256 by = IERC20(tokenY).balanceOf(pair);

        assertEq(rx, bx, "reserveX != balanceX");
        assertEq(ry, by, "reserveY != balanceY");
    }

    function invariant_TotalSupplyGteMinimumIfExists() public view {
        address pair = handler.getPair();
        if (pair == address(0)) return;

        uint256 ts = Pair(pair).totalSupply();
        if (ts == 0) return;
        assertGe(ts, Pair(pair).MINIMUM_LIQUIDITY(), "ts < MINIMUM_LIQUIDITY");
    }

    function invariant_RouterHoldsNoTokens() public view {
        address pair = handler.getPair();
        if (pair == address(0)) return;

        (address tokenX, address tokenY) = handler.getTokens();
        address router = handler.getRouter();

        assertEq(IERC20(tokenX).balanceOf(router), 0, "router holds tokenX");
        assertEq(IERC20(tokenY).balanceOf(router), 0, "router holds tokenY");
    }
}
