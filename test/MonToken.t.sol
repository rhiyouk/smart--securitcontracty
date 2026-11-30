// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, stdError} from "forge-std/Test.sol";
import {MonToken} from "../src/MonToken.sol";

contract MonTokenTest is Test {

    MonToken public token;
    address public Alice = makeAddr("Alice");
    address public Bob = makeAddr("Bob");

    function setUp() public {
        token = new MonToken(1000);
    }

    // Test mint function
    function testMint() public {
        // Alice mint 100 tokens
        token.mint(Alice, 100);

        // Vérifie que le solde d'Alice est de 100 tokens
        assertEq(token.balanceOf(Alice), 100);
    }

    function testNotOwnerMint() public {
        // Alice mint 100 tokens
        vm.prank(Alice);
        vm.expectRevert(MonToken.NotOwner.selector);
        token.mint(Alice, 100);

    }

    function testMintVersAddress0() public {
        vm.expectRevert(MonToken.CantMintToThisAddress.selector);
        token.mint(address(0), 1);
    }

    // Test burn function
    function testBurn() public {
    
        token.burn(150);

        // Vérifie que le solde et totalSupply diminuent 100 tokens
        assertEq(token.balanceOf(address(this)), 1000e18-150);
        assertEq(token.totalSupply(), 1000e18-150);
    }

    function testBurnMoreThanSolde() public {
        vm.expectRevert(MonToken.SoldeInsuffisant.selector);
        token.burn(2000e18);
    }

    // test transfer function
    function testTransfer() public {

        token.transfer(Alice, 100);

        // Vérifie que le solde d'Alice est de 50 tokens
        assertEq(token.balanceOf(Alice), 100);
        // Vérifie que le solde de Bob est de 50 tokens
        assertEq(token.balanceOf(address(this)), 1000e18-100);
    }

    function testTransferInsufficientBalance() public {
        //Transfert all tokens to Alice
        token.transfer(Alice,  1000e18);
        vm.expectRevert(MonToken.SoldeInsuffisant.selector);
        token.transfer(Bob, 150);
    }

    // Test approval and allowance
    function testApproval() public {
        // Alice mint 100 tokens
        vm.prank(Alice);
        token.mint(Alice, 100);

        // Alice approve Bob to spend 50 tokens
        vm.prank(Alice);
        token.approve(Bob, 50);

        // Vérifie que l'allocation de Bob est de 50 tokens
        assertEq(token.allowance(Alice, Bob), 50);
    }

    function testNonApprovedAddress() public {
        // Alice mint 100 tokens
        vm.prank(Alice);
        token.mint(Alice, 100);

        // Bob tries to transfer 50 tokens from Alice without approval
        vm.prank(Bob);
        vm.expectRevert("Autorisation insuffisante");
        token.transferFrom(Alice, Bob, 50);
    }

    // Test transferFrom function
    function testTransferFrom() public {
        // Alice mint 100 tokens
        token.mint(Alice, 100);

        // Alice approve Bob to spend 50 tokens
        vm.prank(Alice);
        token.approve(Bob, 50);

        // Bob transfer 30 tokens from Alice to himself
        vm.prank(Bob);
        token.transferFrom(Alice, Bob, 30);

        // Vérifie que le solde d'Alice est de 70 tokens
        assertEq(token.balanceOf(Alice), 70);
        // Vérifie que le solde de Bob est de 30 tokens
        assertEq(token.balanceOf(Bob), 30);
    }

    function testTransferFromInsufficientAllowance() public {
        
        token.mint(Alice, 100);

        vm.prank(Alice);
        token.approve(Bob, 50);

        vm.prank(Bob);
        vm.expectRevert(MonToken.AutorisationInsuffisante.selector);
        token.transferFrom(Alice, Bob, 60);
    }

    // test transfer to self sans changer le solde et le totalSupply
    function testTransferMyself() public {
        // Alice mint 100 tokens
        token.mint(Alice, 100);

        // Alice transfer 50 tokens to herself
        vm.prank(Alice);
        token.transfer(Alice, 50);

        // Vérifie que le solde d'Alice est toujours de 100 tokens
        assertEq(token.balanceOf(Alice), 100);
        //Verifier que le totalSupply est toujours de 1000 tokens plus 100 tokens minté
        assertEq(token.totalSupply(), 1000e18+100);
    }

    // un test qui prouve qu'un inconnu ne peut pas depenser les tokens d'Alice sans son autorisation
    function testUnknownCannotSpendAliceTokens() public {
        // Alice mint 100 tokens
        token.mint(Alice, 100);

        // Un inconnu essaie de transferer 50 tokens d'Alice à lui-même
        address Unknown = makeAddr("Unknown");
        vm.prank(Unknown);
        vm.expectRevert(MonToken.AutorisationInsuffisante.selector);
        token.transferFrom(Alice, Unknown, 50);
    }

    //test de fuzzing pour tout montant transferé totalSupply ne change pas
    function testFuzzingTransfer(uint256 montant) public {
        // Alice mint 100 tokens
        token.mint(Alice, 500);

        montant = bound(montant, 0, 500);
        // Alice transfer montant tokens to Bob
        vm.prank(Alice);
        token.transfer(Bob, montant);

        //Verifier que la balance d'Alice et Bob fond les 500
        assertEq(token.balanceOf(Alice) + token.balanceOf(Bob), 500);
        // Vérifie que le totalSupply est toujours de 1000 tokens plus 100 tokens minté
        assertEq(token.totalSupply(), 1000e18+500);
    }

}