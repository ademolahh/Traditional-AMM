//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { MockUsdc, MockWeth } from "../mock/MockERC20.sol";
import { Test } from "forge-std/Test.sol";
import { Pair } from "src/Pair.sol";

contract PairTest is Test {
    Pair pair;

    MockWeth tokenX;
    MockUsdc tokenY;

    function setUp() public {
        tokenX = new MockWeth();
        tokenY = new MockUsdc();

        pair = new Pair(address(tokenX), address(tokenY));
    }
}
