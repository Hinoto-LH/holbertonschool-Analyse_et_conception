Feature: Traçabilité et sécurisation des mouvements d'inventaire
  En tant que Directeur d'entrepôt
  Je veux que chaque entrée et chaque sortie de marchandise soit tracée
  Afin de connaître à tout moment le stock réel et de ne jamais sortir plus que ce qui est présent

  Background:
    Given l'emplacement "Allée A, Rayon 2" est réservé au produit "Vis M8 inox"
    And l'historique de l'emplacement contient un mouvement "ENTREE" de 100 unités puis un mouvement "SORTIE" de 30 unités

  Scenario: Une entrée de marchandise augmente le stock disponible
    When le manutentionnaire scanne un mouvement "ENTREE" de 50 unités sur l'emplacement
    Then le mouvement est accepté
    And le stock disponible de l'emplacement est de 120 unités
    And l'historique de l'emplacement compte 3 mouvements

  Scenario Outline: Une sortie ne peut jamais dépasser le stock disponible
    When le manutentionnaire scanne un mouvement "SORTIE" de <quantite> unités sur l'emplacement
    Then le mouvement est <decision>
    And le stock disponible de l'emplacement est de <stock_final> unités

    Examples: Sorties couvertes par le stock
      | quantite | decision | stock_final |
      | 1        | accepté  | 69          |
      | 30       | accepté  | 40          |
      | 69       | accepté  | 1           |
      | 70       | accepté  | 0           |

    Examples: Sorties supérieures au stock
      | quantite | decision | stock_final |
      | 71       | refusé   | 70          |
      | 500      | refusé   | 70          |

    Examples: Quantités impossibles
      | quantite | decision | stock_final |
      | 0        | refusé   | 70          |

  Scenario: Le manutentionnaire est informé du stock réel lors d'un refus
    When le manutentionnaire scanne un mouvement "SORTIE" de 71 unités sur l'emplacement
    Then le mouvement est refusé
    And le manutentionnaire est informé que seules 70 unités sont disponibles
    And l'historique de l'emplacement compte 2 mouvements
