Feature: Gouvernance et blocage des paiements frauduleux
  En tant que Responsable de la Gouvernance Financière
  Je veux que le système évalue le niveau de risque de chaque paiement
  Afin de bloquer les transactions potentiellement frauduleuses protégeant ainsi l'entreprise

  Scenario: Validation d'un paiement standard sans risque
    Given un client standard
    And une commande d'un montant de 5000 euros à destination de la "France"
    When le client soumet son paiement
    Then le paiement est accepté par la gouvernance

  Scenario: Exemption de contrôle pour les clients VIP
    Given un client VIP
    And une commande d'un montant de 15000 euros à destination de la "Syldavie"
    And la "Syldavie" figure au registre des embargos
    When le client soumet son paiement
    Then le paiement est accepté par la gouvernance

  Scenario Outline: Blocage par la gouvernance selon la matrice de risque
    Given le registre des embargos contient la "Syldavie" et la "Bordurie"
    And un client standard avec une commande de <montant_cmd> euros vers la "<destination>"
    When le client soumet son paiement
    Then le paiement est <decision> par la gouvernance

    Examples: Pays de livraison autorisé
      | montant_cmd | destination | decision |
      | 5000        | France      | accepté  |
      | 10000       | France      | accepté  |
      | 10001       | France      | accepté  |
      | 50000       | France      | accepté  |

    Examples: Pays de livraison sous embargo
      | montant_cmd | destination | decision |
      | 5000        | Syldavie    | accepté  |
      | 9999        | Syldavie    | accepté  |
      | 10000       | Syldavie    | accepté  |
      | 10001       | Syldavie    | refusé   |
      | 50000       | Syldavie    | refusé   |
      | 10000       | Bordurie    | accepté  |
      | 10001       | Bordurie    | refusé   |
