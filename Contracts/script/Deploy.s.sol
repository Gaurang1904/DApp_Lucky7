// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/MockUSDT.sol";
import "../src/Bank.sol";
import "../src/Game.sol";

contract DeployGame is Script {
    function run() external {
        // --- 1️⃣ Load deployer private key from .env ---
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        address deployer = vm.addr(deployerPrivateKey);

        // --- 2️⃣ Setup initial parameters ---
        uint256 initialSupply = 1_000_000e6;        // 1,000,000 USDT (6 decimals)
        address feeWallet = 0x90F79bf6EB2c4f870365E785982E1f101E93b906; // Treasury wallet for 5% fee
        address ownerWallet = deployer;             // Primary admin / liquidity provider

        // --- 3️⃣ Multisig configuration ---
        // You can set these manually or pull from .env
        address[] memory signers = new address[](3);
        signers[0] = deployer;                      // signer1
        signers[1] = 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;      // signer2
        signers[2] =     0x70997970C51812dc3A010C7d01b50e0d17dc79C8;      // signer3
        uint8 minSignatures = 2;                    // Require 2-of-3 approvals

        vm.startBroadcast(deployerPrivateKey);

        // --- 4️⃣ Deploy MockUSDT ---
        MockUSDT token = new MockUSDT();
        token.mint(ownerWallet, initialSupply);
        console.log("MockUSDT deployed at:", address(token));

        // --- 5️⃣ Deploy Bank (with multisig) ---
        Bank bank = new Bank(address(token), ownerWallet, signers, minSignatures);
        console.log("Bank deployed at:", address(bank));

        // --- 6️⃣ Deploy Game (with multisig) ---
        Game game = new Game(address(bank), ownerWallet, feeWallet, signers, minSignatures);
        console.log("Game deployed at:", address(game));

        // --- 7️⃣ Wire Bank ↔ Game ---
        bank.setGame(address(game));
        console.log("Linked Bank to Game");

        // --- 8️⃣ Add initial liquidity ---
        uint256 liquidityAmount = 1_000e6; // 1,000 USDT
        token.approve(address(bank), liquidityAmount);
        bank.addLiquidity(liquidityAmount);
        console.log("Liquidity added:", liquidityAmount);

        vm.stopBroadcast();

        console.log("----------------------------");
        console.log("Deployment complete!");
        console.log("Token:    ", address(token));
        console.log("Bank:     ", address(bank));
        console.log("Game:     ", address(game));
        console.log("Owner:    ", ownerWallet);
        console.log("FeeWallet:", feeWallet);
        console.log("Signers:  ", signers[0], signers[1], signers[2]);
    }
}
