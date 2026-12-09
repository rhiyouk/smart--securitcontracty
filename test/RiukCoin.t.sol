// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Test, stdError} from "forge-std/Test.sol";
import {RiukCoin} from "../src/RiukCoin.sol";

contract RiukCoinTest is Test {

    RiukCoin public riukCoin;
    address public Alice = makeAddr("Alice");
    address public Bob = makeAddr("Bob");
    address public treasury;

    function setUp()  public {
        riukCoin = new RiukCoin(treasury);
    }

    function testEveryOneCanUnpaused() public {

        //Mint
        riukCoin.mint(msg.sender, 100);

        //Mettre les transfer en pause 
        riukCoin.pause();

        //Alice un utilisateur random enleve la mise en pause
        vm.prank(Alice);
        riukCoin.unpause();

        //Transfer des coin a Alice
        riukCoin.transfer(Alice, 50);

        //Verifier si le transfere a marcher apres que Alice ait mise en marche le contrat
        assertEq(riukCoin.balanceOf(Alice), 50, "Le solde Alice");

    }

    function testAnyoneCanBlacklist() public {

        //Mint
        riukCoin.mint(msg.sender, 100);

        //Alice blacklist Bob
        vm.prank(Alice);
        riukCoin.setBlacklist(Bob, true);

        //Verifier que alice a blackliste Bob
        assertTrue(riukCoin.blacklisted(Bob), "Alice a blackliste Bob");

    }

    function testcanMakeATransferEvenOnBlackList() public {

        //Mint
        riukCoin.mint(msg.sender, 100);

        //blacklister Alice
        riukCoin.setBlacklist(Alice, true);

        //Transfer des coin a Bob
        riukCoin.transfer(Alice, 50);

        //Verifier que Alice a recu le transfert meme blackliste
        assertEq(riukCoin.balanceOf(Alice), 50, "Le solde d' Alice");
    }

    function testInfinityallowance() public {

        //Mint
        riukCoin.mint(msg.sender, 100);

        //Transfer a  Alice
        riukCoin.transfer(Alice, 200);

        //Alice approve Bob de 50 Coin
        vm.prank(Alice);
        riukCoin.approve(Bob, 50);

        //TransferFrom Alice addresse par Bob
        vm.prank(Bob);
        riukCoin.transferFrom(Alice, Bob, 50);
        vm.prank(Bob);
        riukCoin.transferFrom(Alice, Bob, 50);

        //Bob a retire 100 chez alice et il a encore la permission de retirer
        assertEq(riukCoin.balanceOf(Bob), 100, "Le solde Bob est de 100");
        assertEq(riukCoin.allowance(Alice, Bob), 50);

    }

    function testBurnNotWorkWell() public {

        //Transfer a  Alice
        riukCoin.transfer(Alice, 200);

        uint256 fee = 200 * riukCoin.feeBps() / 10000;
        assertEq(riukCoin.balanceOf(Alice), 200 - fee, "Le solde d'Alice");
        assertEq(riukCoin.totalSupply(), 100_000e18, "Supply total");

        vm.prank(Alice);
        riukCoin.approve(Bob, 100);

        //Burn
        vm.prank(Bob);
        riukCoin.burnFrom(Alice, 100);

        //Le solde d'Alice addresse diminue mais pas le supply total
        assertEq(riukCoin.balanceOf(Alice), 100 - fee, "Le solde d'Alice");
        assertEq(riukCoin.totalSupply(), 100_000e18, "Supply total");

        //Bob peut toujours burn les fonds d'Alice
        vm.prank(Bob);
        riukCoin.burnFrom(Alice, 100- fee);

        //Le solde d'Alice addresse diminue mais pas le supply total
        assertEq(riukCoin.balanceOf(Alice), 0, "Le solde d'Alice");
        assertEq(riukCoin.totalSupply(), 100_000e18, "Supply total");
    }

    function testhighFee() public {

        //Transfer a  Alice
        riukCoin.transfer(Alice, 200);

        //setFee to 100%
        riukCoin.setFee(10000);

        vm.prank(Alice);
        riukCoin.approve(Bob, 100);

        //Transfer
        vm.prank(Bob);
        riukCoin.transferFrom(Alice, Bob, 100);

        //Le solde d'Alice addresse diminue mais pas le supply total
        assertEq(riukCoin.balanceOf(Alice), 98, "Le solde d'Alice");
        assertEq(riukCoin.balanceOf(Bob), 0, "Le solde de Bob");

    }

    //Sur certains fonctions de test j'ai pas inclus les frais, cela fonctionne parce que les sommes transferees 
    //sont peu et que solidity fait des arrondi a corriger apres

} 