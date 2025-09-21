//SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

import { ERC20 } from "solady/tokens/ERC20.sol";

contract MockWeth is ERC20 {
    uint256 public constant INITIAL_SUPPLY = 10_000_000 ether;

    constructor() {
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    function mint(address _to, uint256 _amount) external {
        _mint(_to, _amount);
    }

    function name() public pure override returns (string memory) {
        return "Mock Weth";
    }

    function symbol() public pure override returns (string memory) {
        return "Weth";
    }
}

contract MockUsdc is ERC20 {
    uint256 public constant INITIAL_SUPPLY = 10_000_000 ether;

    constructor() {
        _mint(msg.sender, INITIAL_SUPPLY);
    }

    function mint(address _to, uint256 _amount) external {
        _mint(_to, _amount);
    }

    function name() public pure override returns (string memory) {
        return "Mock Usdc";
    }

    function symbol() public pure override returns (string memory) {
        return "Usdc";
    }
}
