RiukStake permet de staker de l'ETH pour gagner des tokens de récompense RWD, proportionnellement au montant et au temps. Chaque staker choisit une durée de verrouillage. Un signer hors chaîne peut aussi accorder des bonus en RWD par signature.

Hypothèses de confiance

    .   L'owner est un multisig de confiance. Il peut régler rewardRate entre 0 et 1e16, changer le signer et distribuer des bonus.
    .   Personne d'autre que le staker lui-même ne doit pouvoir retirer ses ETH, pas même l'owner.

Déploiement (sur Ethereum et Arbitrum) :

    1. déployer RewardToken ;
    2. déployer StakingVault avec l'adresse du token ;
    3. appeler reward.setMinter(vault) ;
    4. appeler vault.setSigner(signerHorsChaine).