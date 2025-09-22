# Traditional AMM (Uniswap V2–Inspired)

This project implements a **simple constant-product AMM** (Automated Market Maker) inspired by Uniswap V2.  
It is intended for educational and experimental purposes, not production use.

---

## Features

- **Pair contract**

  - Manages liquidity pools for two ERC20 tokens.
  - Tracks reserves and enforces the `x * y ≥ k` invariant.
  - Provides minting and burning of LP tokens.
  - Supports token swaps with a configurable fee.

- **Router contract**

  - Adds/removes liquidity via the Pair.
  - Executes swaps in both directions (`tokenX → tokenY` and `tokenY → tokenX`).
  - Handles slippage protection via `amountMin` checks.

- **Factory contract**

  - Deterministically deploys new Pair contracts (CREATE3).
  - Maintains a registry of created pairs.

- **Error handling**

  - Explicit custom errors for all critical conditions (e.g., `ZeroLiquidity`, `ZeroInput`, `InsufficientReserves`, `InvariantCheckFailed`).
  - Strong invariant checks to prevent pool imbalance.

- **Testing**
  - Unit tests for add/remove liquidity, swaps, and invariants.
  - Integration tests covering front-running, invalid quotes, and revert conditions.
  - Property-based handlers for fuzzing liquidity and swap operations.

---

## Swap Model (Difference from Uniswap V2)

Unlike Uniswap V2’s **“input → output” swap style**, this implementation follows a **“directional swap” style**:

- **Uniswap V2**:  
  The swap function receives one token amount (`amountIn` or `amountOut`) and calculates the corresponding amount of the other token, enforcing balance changes implicitly.

- **This AMM**:  
  The Router **explicitly decides swap direction**:

  - `buy = true`: User provides `tokenY` (e.g., DAI) and receives `tokenX` (e.g., WETH).
  - `buy = false`: User provides `tokenX` (WETH) and receives `tokenY` (DAI).

  This makes the swap function simpler and less “ambiguous” than Uniswap’s model, but also less flexible.  
  In practice:

  - **Buy WETH with DAI** → `getAmountXOut(amountInDAI, reserveX, reserveY)`
  - **Sell WETH for DAI** → `getAmountYOut(amountInWETH, reserveX, reserveY)`

> ⚠️ Note: This difference means the swap flow is slightly stricter than Uniswap V2. The caller must always specify the correct `buy` flag, rather than letting the contract infer direction from parameters.

---

## Design Notes

- **Invariant:** Enforces `x * y ≥ k` (after fees).
- **Fees:** Collected at swap time via a `FEE_FACTOR / BASIS_POINT` multiplier.
- **LP Tokens:** Standard ERC20 representing pool shares, with `MINIMUM_LIQUIDITY` locked forever.
- **Reserves:** Stored and updated only after each interaction to prevent reentrancy attacks.

---

## Limitations

- ❌ **No Flash Loans**

  - This AMM does not allow flash loan–style operations.
  - Reserves are checked strictly after each swap, so you cannot borrow and repay within the same transaction.

---

## TODOs

- [ ] Implement TWAP oracle for on-chain price feeds.
- [ ] Add fee distribution logic (currently fees remain locked in the pool).
- [ ] Expand to multi-hop swap support in the Router.

---

## Getting Started

### Install dependencies

```bash
forge install
```

### Run tests

```bash
forge test -vvvv
```

### Project structure

```
src/
  Pair.sol         # Liquidity pool contract
  Router.sol       # Router for adding/removing liquidity & swaps
  PairFactory.sol  # Factory for creating pairs
  interfaces/      # Contract interfaces
test/
  units/           # Unit tests for Pair and Router
  integration/     # Scenario-based tests
  mock/            # Mock tokens for testing (WETH, DAI)
```

---

## Example Flows

- **Add liquidity**:  
  Supply WETH and DAI in proportion to reserves to mint LP tokens.

- **Buy WETH with DAI**:  
  Call `router.swap({ amountIn: daiAmount, buy: true, ... })` → receives WETH.

- **Sell WETH for DAI**:  
  Call `router.swap({ amountIn: wethAmount, buy: false, ... })` → receives DAI.

---
