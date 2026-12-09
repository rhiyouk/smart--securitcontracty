## Finding sur RiukCoin

### Controle d'Acces
. Titre: Manipulation sur la fonction unpaused
. Gravite: Medium, Impact sur la fonction transfer;
. Description: Tout utilisateur peut desactiver la mise en pause du contract via la fonction unpause() qui est public et sans protection.
. PoC: testEveryOneCanUnpaused
. Correction recommandée : Mettre un modifier (plus simple) 

### BlackList
. Titre: Controle sur le blacklist
. Gravite: High, Impact sur la fonction transfer;
. Description: Tout utilisateur peut blacklister un autre user et meme l'owner et l'addresse de tresorerie, ce qui represente une faille critique pour tous les utilisateurs 
. PoC: testAnyoneCanBlacklist
. Correction recommandée : Mettre un modifier (plus simple) et un controle sur l'utilisateur qui peuvent pas etre blackliste.

### Controle d'Autorisation
. Titre : Controle sur allowance
. Gravite : High, Impact sur les fonds des utilisateurs
. Description: Dans la fonction transferFrom l'allowance n'est pas mise a jour apres un transfer ce qui peut entrainer un prelevement de fond sans autorisation
. PoC : testInfinityallowance
. Correction recommandée : Mettre a jour l'allowance dans la fonction transferFrom.

### Burn
. Titre : Burn incomplete
. Gravite : High, inpact sur le totalSupply
. Description: Dans la fonction burnFrom, le token est brule sur le wallet mais pas sur le totalsupply et l'autorisation aussi ne diminue pas ce qui entariner la destruction d'un wallet.
. PoC : testBurnNotWorkWell
. Correction recommandée : Mettre a jour le totalsupply apres le burn.

### Frais raisonnable
. Titre : Limite sur les frais
. Gravite: Medium, Impact sur les montant des utilisateur
. Description: Des frais enorme peuvent etre applique si l'owner est malveillant peut prelever la totalite du montant des utilisateurs
. PoC: testhighFee
. Correction recommandée : Mettre une limite maximal de frais qu'un owner est autorise a preleve sur un transfer.

### Transfer sur un user BlackList
. Titre: Transfer sur un user BlackList
. Gravite: Low, aucune impact sur le contact peu etre burner;
. Description: Un utilisateur blaclistee peut recevoir un transfer sans probleme 
. PoC: testcanMakeATransferEvenOnBlackList
. Correction recommandée : Il faut verifier que l'envoyeur ou le receveur n'est pas sur la iste blackliste (le from, le to et le msg.sender)

### Event
.Titre: Event Manquant 
.Gravite: Low,
.Description: Aucune event n'est emit pour signaler le changement des frais, la mise en pause, la reprise du contact et les utilisateurs blacklistes
.Poc: Nan
.Correction Recommandee: Emettre un event avant la mise a jour du frais, la pause, l'unpaused et blacklist.

### Pragma flottant
. Titre: Pragma flottant
. Gravite: Informatif 
. Desciption: Le contrat Cagnotte utilise un pragma flottant ^0.8.20 ce qui permet de l'execute sur (0.8.20 à 0.9.0 exclu) ce n'est pas en soi un finding critique mais mettre le Contrat sur une version fixe est la meilleur solution
.Preuve (PoC) : NaN
.Correction recommandée. Mettre un pragma fixe.

### Variable constant
. Titre: Variable constant
. Gravite: Informatif 
. Desciption: Les variables name, symbol, decimals soit des variables qui vont pas changer d'etat durant leur cycle de vie, les mettre comme constant pour economiser du gas lors du deploiement
.Preuve (PoC) : NaN
.Correction recommandée. Mettre des variables constant a name, symbol et decimals

### Autres faille
Perte de precision sur les frais, tranfert vers soi-meme qui augmente le solde.

