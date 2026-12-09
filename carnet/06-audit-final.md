# Rapport d'audit — RiukStake

| | |
| --- | --- |
| **Auditeur** | Riuk |
| **Date** | 07/12/2026 |
| **Périmètre** | `src/RiukStake.sol` (`RewardToken`, `StakingVault`) |
| **Commit audité** | `<hash du commit>` |
| **Méthode** | revue manuelle ligne par ligne + PoC Foundry (`test/RiukStake.t.sol`) |

---

## 1. Résumé

| Gravité | Nombre |
| --- | --- |
| High | 4 |
| Medium | 3 |
| Low | 5 |
| Informatif | 3 |
| **Total** | **15** |

**Conclusion en 2-3 phrases** : 
Le contract dans son  état actuel ne doit pas etre deploye. Plusieurs faille critique qui permettrai a un attaquqnt de modifier l'etat du contrat, de vider les soldes.

---

## 2. Hypothèses de confiance (tirées du README)

- L'owner est de confiance pour : L'owner est un multisig de confiance. Il peut régler rewardRate entre 0 et 1e16, changer le signer et distribuer des bonus.
- Interdit par le README : Personne d'autre que le staker lui-même ne doit pouvoir retirer ses ETH, pas même l'owner.
- Chaînes de déploiement : Ethereum Mainnet (Chain ID: 1), Arbitrum One (Chain ID: 42161)

---

## 3. Gravité : la grille utilisée

| Gravité | Critère |
| --- | --- |
| High | perte de fonds ou fonction principale cassée, attaque réaliste |
| Medium | impact réel mais limité, ou attaque sous conditions |
| Low | faible impact |
| Informatif | bonne pratique, lisibilité, style |

---

## 4. Findings

<!-- Numérotation : H-01, H-02… M-01… L-01… I-01… Du plus grave au moins grave. -->

### [H-01] Pas de contrôle d'accès sur `setMinter()` : un attaquant peut devenir le minter

**Gravité** : High
- **Impact** : Creation des RWD à sa guise et le minter vers n'importe quel addresse.
- **Probabilité** : N'importe qui excecute la fonction `setMinter()`, à condition d'etre le premier à l'executer.

**Contrat / fonction** : `RewardToken.setMinter(address _minter)` (ligne 17-20)

**Description**
la `setMinter()` du contract RewardToken ne possede pas de controle d'accès, cette fonction permet d'assigner le role de minter a une addresse, un role tres important et qui n'importe qui peut se voir attribuer ce role et cette personne peut etre un attaquant. Et pas d'event pour signaler qui est le minter

```solidity
function setMinter(address _minter) external {
    require(minter == address(0), "Minter deja defini");
    minter = _minter;
}
```

**Scénario d'attaque**
1. Alice a 0 RWD remarque que le contrat est deployer mais que le minter n'est pas encore defini et qu'elle peut devenir ce minter
2. Alice appelle la fonction `setMinter()` et devient minter et mint des token vers son addresse
3. Résultat : Alice se retrouve avec 100 RWD qu'elle a minter vers son addresse et peut recommencer l'operation

**Preuve (PoC)** : `test/RiukStake.t.sol` → `testAnyOneCanBeMinterRewardToken`
Résultat vérifié :  l'attaquant passe de 0 RWD à 100 ETH .

**Correction recommandée**

```solidity
function setMinter(address _minter) external onlyOwner {
    require(minter == address(0), "Minter deja defini");
    require(_minter != address(0), "Minter nul");
    minter = _minter;
    emit MinterRole("Minter", _minter);
}
```

---

### [H-02] Findind de réentrance dans  `withdraw()`

**Gravité** : High
- **Impact** :Un attaquant pourrait etre videe tout les ETH stacker.
- **Probabilité** : N'importe qui connaissant le fonctionnement de la réentrance.

**Contrat / fonction** : `StakingVault.withdraw()` (ligne 99-108)

**Description**
la fonction `withdraw` ne respecte pas le pattern Checks-Effects-Interactions et creer un finding criquiute qui permettrait a un attaquqnt de vider tout les ETH stacker.

```solidity
(bool ok, ) = msg.sender.call{value: p.amount}("");
require(ok, "Echec");
totalStaked -= p.amount;
positions[msg.sender].amount = 0;
```

**Scénario d'attaque**
1. Alice et Bob vienne stacker des ETH (respectivement 5 chacun) en esperant des RWD et pouvoir retirer leur ETH apres la duree de stacking defini 
2. Attacker remarque le contract est vulnerable a la reentrancy qu'il peut vider les actifs stacker, il met au point son programme malveillant 
3. Résultat : Attacker se retrouver avec les fonds stacker d'Alice et Bob et a vider tous les ETH

**Preuve (PoC)** : `test/RiukStake.t.sol` → `testReentranceAttackOnStakingVault`
Résultat vérifié :  l'attaquant passe de 0 RWD à 100 ETH .

**Correction recommandée**

```solidity
function withdraw() external  {
    Position storage p = positions[msg.sender];
    uint256 amount = p.amount;
    require(amount > 0, "Rien a retirer");
    require(block.timestamp >= p.unlockTime, "Verrouille");
    _update(msg.sender);
    p.amount = 0;
    totalStaked -= amount;
    (bool ok, ) = msg.sender.call{value: amount}("");
    require(ok, "Echec");
}
```

---

### [H-03] Findind sur la recolte des récompenses `claim()`

**Gravité** : High
- **Impact** : Vol de recompenses accumulees dess stackers.
- **Probabilité** : Pas de condition particulier.

**Contrat / fonction** : `StakingVault.claim(address user)` (ligne 110-115)

**Description**
la fonction `claim` calcule la recompense de l'user et le remet a Zero mais les mint a msg.sender donc om peut reclamer les recompenses d'autre User.

```solidity
function claim(address user) external {
    _update(user);
    uint256 r = pendingRewards[user];
    pendingRewards[user] = 0;
    reward.mint(msg.sender, r);
}
```

**Scénario d'attaque**
1. Alice  stacker des ETH (respectivement 5 chacun) en esperant des recompenses
2. Attacker remarque qu'il n'y a pas de verification reelle sur la personne qui veut reclamer les bonus
3. Attacker reclame les bonus a la place des utilisateur
4. Résultat : Attacker se retrouve avec les bonus d'autres User.

**Preuve (PoC)** : `test/RiukStake.t.sol` → `testVolDeRecompenses`
Résultat vérifié :  l'attaquant repart avec les recompenses d'Alice .

**Correction recommandée**

```solidity
function claim() external {
    _update(msg.sender);
    uint256 r = pendingRewards[msg.sender];
    require(r > 0, "Rien a reclamer");
    pendingRewards[msg.sender] = 0;
    reward.mint(msg.sender, r);
    emit Claimed(msg.sender, r);
}
```

---

### [H-04] Utilisation de tx.origin pour verifier l'owner dans  `setRewardRate()`

**Gravité** : High
- **Impact** : Avec un taux enorme un attaquant peut minter une quantite enorme de RWD via claim.
- **Probabilité** : Pas de condition particulier.

**Contrat / fonction** : `StakingVault.setRewardRate(uint256 newRate)` (ligne 125-128)

**Description**
la fonction `setRewardRate` controle l'owner via l'instruction ` tx.origin == owner`, or tx.origin peut etre un contrat piege, un EOA.

```solidity
function setRewardRate(uint256 newRate) external {
        require(tx.origin == owner, "Pas owner");
        rewardRate = newRate;
    }
```

**Scénario d'attaque**
1.  Attacker remarque qla condition pour modifier le rewardRate
2. Attacker met en place un contravct  piege pour modifie le rewardRate
3. Attacker reussit a se faire passer pour un owner et modifier le rewardRate

**Preuve (PoC)** : `test/RiukStake.t.sol` → `testPhishingTxOrigin`
Résultat vérifié :  Un contract tiers malveillant peu modifier le rewardRate

**Correction recommandée**

```solidity
uint256 public constant MAX_RATE = 1e16;

function setRewardRate(uint256 newRate) external onlyOwner {
    require(newRate <= MAX_RATE, "Taux trop eleve");
    emit RewardRateChanged(rewardRate, newRate);
    rewardRate = newRate;
}
```

---

### [M-01] Replay de Signature

**Gravité** : Medium 
— impact : Utilisation d'une signature sur de chaines differentes

**Contrat / fonction** : `StakingVault.claimBonus(uint256 amount, uint8 v, bytes32 r, bytes32 s)` (ligne 117-123)

**Description** : Le hash signé contient seulement l'utilisateur et le montant, pas de block.id, de nonce, mi de date d'expiration et donc une signature peut etre utiliser pluisiurs fois et sur pluisieurs chaines.

**Preuve (PoC)** :  `test/RiukStake.t.sol` → `testReplayEntreDeploiements`

**Correction recommandée** : Inclure la chaine Id, un nonce et date d'expiration de la signature.

---

### [M-02] Creation des doublons dans la variable `stakers` et risques de DoS

**Gravité** : Medium 
— impact : Creation des memes address dans la variables stakers plusieurs fois; 
- probabilité : N'importe qui peut se duplicquer pluisieurs fois à condition qu'un retarit de stack ait deja effectue

**Contrat / fonction** : `StakingVault.stake(uint256 lockDays)` (ligne 79-89)

**Description** : l'instruction `if (p.amount == 0)` est utilise pour verifier si un address existe deja dans la variable stakers mais si l'utilisateur a deja staker et fait un retrait cette instruction reste vrai ce qui cree un doublons dans la variables `stakers` ce qui peut aussi entrainer une attaque DoS

**Preuve (PoC)** : 

**Correction recommandée** : Verifier que l'utilsateur n'existe pas dans le tableau par un autre moyen

---

### [M-03] Possibilite d'echec de transfer lors d'une urgence

**Gravité** : Medium 
— impact : Depend du context dans lequel on veut faire appelle a cette fonction; 
- probabilité : Lors de changement de proxy, lors d'une attaque

**Contrat / fonction** : `StakingVault.emergencyWithdraw(address payable to)` (ligne 140-142)

**Description** : Cette fonction est cense envoyer tous les fonds stackees vers un autre addresse mais la fonction traansfer peut echouer du a une insufisance de gaz et peut etre critique selon le contexte

**Preuve (PoC)** : 

**Correction recommandée** :
```solidity
function emergencyWithdraw(address payable to) external onlyOwner {
    (bool ok, ) = to.call{value: address(this).balance}("");
    require(ok, "Echec");
}
```
---

### [L-01] Mint vers address(0)

**Gravité** : Low
- **Impact** : Impact la logique de mint et de burn de token.

**Contrat / fonction** : `RewardToken.minter(address to, uint256 amount)` (ligne 17-20)

**Description** : Le minter peut minter des token vers l'address(0) sans que l'operation n'echoue ce qui impact la logique (mint/burn) et ces token minter ne sont pas utilisable et augmente le totalSupply.

**Correction recommandée** : …
```solidity
function mint(address to, uint256 amount) external {
    require(msg.sender == minter, "Pas minter");
    require(to != address(0), "Mint vers address(0) interdit");
    require(amount > 0, "Montant nul");

    totalSupply += amount;
    balanceOf[to] += amount;
    emit Transfer(address(0), to, amount);
}
```
---

### [L-02] Event non emis sur `Stake`

**Gravité** : Low

**Description** : Pas d'event emis lors des stakes, retrait, collecte de Bonus, d'emission de signature pour garder une trace des activites importantes  dans un fichier log.

**Correction recommandée** : Creer des events manquants pour les fonctions essentielles `approve(address spender, uint256 amount)`, `stake(uint256 lockDays)`, `withdraw() `, `claimBonus(uint256 amount, uint8 v, bytes32 r, bytes32 s)`, `setSigner(address newSigner)`
---

### [L-03] Troncation silencieuse

**Gravité** : Low

**Description** : Dans `StakingVault.stake(uint256 lockDays)`, l'instruction uint128(msg.value), peut tronquer en silence msg.value qui est de type uint256, en pratique cette valeur est atteingnable mais reste un finding

**Correction recommandée** : Eviter la conversions vers un type plus petit
---

### [L-04] Jour minimum de stacking

**Gravité** : Low

**Description** : Dans `StakingVault.stake(uint256 lockDays)`, le stacker peut definir n'importe quelle jour de stacking sans probleme

**Correction recommandée** : Definir une duree minimum de stacking
---

### [L-05] Possibilite que les utilisateurs continuent de stacker apres une urgence

**Gravité** : Low

**Description** : La fonction `emergencyWithdraw(address payable to)` permet de retirer tout le fond stacker lors d'une urgence(attaque) mais le contract continue de recevoir de stack

**Correction recommandée** : Mettre en place une fonctions pause qui met en pause les fonctions sensibles du contract  lors d'une urgence
---

### [I-01] Pragma flottant

**Description** : le pragma du contract des contracts RewardToken et StakingVault est un pragma flottant ^0.8.20 ce qui permet de l'execute sur (0.8.20 à 0.9.0 exclu) ce n'est pas en soi un finding critique mais mettre le Contrat sur une version fixe est la meilleur solution et fait partie des best pratice

**Correction recommandée** : 
```solidity
pragma solidity 0.8.20;
```

---

### [I-02] Verification montant a transferer

**Description** : Dans les fonction `transfer` et `transferFrom` il n'y a pas de verification sur les montants transfere, si le sender a ce solde ou non, cela n'est pas critique car des les version 0.8.x de solidity, il y aura un revert automatique d'underflow ou overflow et rien n'indique qu'il est interdit d'envoye 0 token mais la bonne pratique nous oblige a faire ces verification 
**Correction recommandée** : 
```solidity
require(amount > 0, "Solde Insufisant");
//transfer
require(balanceOf[msg.sender] > amount, "Solde Insufisant");
//transferFrom
require(balanceOf[from] > amount, "Solde Insufisant");
```

---

### [I-03] Variable immutable 

**Description** : Dans le contract StakingVault la variable owner, Pour la bonne pratique doit etre immutable 
**Correction recommandée** : 
```solidity
address public immutable owner;
```

---


## 5. Points vérifiés sans problème

<!-- Montre que tu as regardé, et évite les faux positifs. -->

---
