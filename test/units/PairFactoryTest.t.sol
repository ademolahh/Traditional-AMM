//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { Test } from "forge-std/Test.sol";
import { IPairFactory, PairFactory } from "src/PairFactory.sol";

contract PairFactoryTest is Test {
    PairFactory factory;

    function setUp() public {
        factory = new PairFactory();
    }

    function test_createPair() public {
        vm.expectRevert(IPairFactory.IdenticalTokens.selector);
        factory.createPair(address(0), address(0));

        vm.expectRevert(abi.encodeWithSelector(IPairFactory.InvalidToken.selector, address(0), address(1)));
        factory.createPair(address(0), address(1));

        address pair = factory.createPair(address(0xa0), address(0x0b));

        vm.expectRevert(IPairFactory.TokenAlreadyExists.selector);
        factory.createPair(address(0xa0), address(0x0b));

        assertEq(factory.getPair(address(0x0b), address(0xa0)), pair);
    }
}
