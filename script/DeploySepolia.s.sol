// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {Script} from "forge-std/Script.sol";
import {OKKA} from "../src/Genesis.sol";

contract DeploySepolia is Script {
    function run() external returns (OKKA token) {
        require(block.chainid == 421614, "Arbitrum Sepolia only");
        address[] memory signers = vm.envAddress("OKKA_TEST_SIGNERS", ",");
        require(signers.length == 11, "11 test signers required");
        address[8] memory council;
        address[3] memory treasury;
        for (uint256 i; i < 8; i++) council[i] = signers[i];
        for (uint256 i; i < 3; i++) treasury[i] = signers[i+8];
        vm.startBroadcast();
        token = new OKKA(council, treasury);
        vm.stopBroadcast();
        require(token.totalSupply() == 21_000_000_000 ether, "supply");
        require(token.balanceOf(address(token)) == token.totalSupply(), "balance");
    }
}
