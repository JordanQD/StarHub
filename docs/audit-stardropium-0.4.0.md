# Stardropium 0.4.0 — catalogue A5-T7 remesuré *(2026-12-27)*

Chantier **A5-T11**, ouvert le jour même par le relevé des sources : le journal
Nexus de Stardropium s'arrête à la 0.2.2-beta, et le commit `42a8bc0`
(« Update Stardropium to 0.4.0 », 54 fichiers) ajoute un `HarmonyConflictGuard`
et une dizaine de modules.

## Ce qui a été lu

- **Stardropium 0.4.0 : les sources publiques** (`ArshiaS1381/StardropiumMod`,
  commit `42a8bc0`), pas la DLL. Le parc porte la **0.3.0** (`.Stardropium`,
  en pause) : la DLL 0.4.0 n'a pas été décompilée. Rien n'a été exécuté.
- **UltraSmooth 2.9.23** et **Radiance 2.5.2** : DLL décompilées du parc
  (ilspycmd 10.1.1), copies et sorties dans
  `~/Outils/analyses/{ultrasmooth-2.9.23,radiance-2.5.2}/`.
- Termes de comparaison : Stardropium 0.3.0 (décompilation gardée),
  StardewOptimizer 3.0.3, SinZ Speedy Solutions 1.1.0, Loading Optimizer 1.0.0.

Relevé des cibles nommées (`AccessTools.Method(typeof(T), "m")`,
`nameof(T.m)`, `"T:m"`, et la convention `Type__méthode__Prefix`), puis lecture
à la main de chaque candidat neuf. Le script est un relevé heuristique : il
sous-compte (16 des 21 méthodes du catalogue pour la 0.3.0 — les cinq autres,
typées par variable, ont été vérifiées par présence du nom dans les deux
versions du code).

## Résultat : 21 → 23 méthodes UltraSmooth × Stardropium

Cinq cibles communes apparaissent au relevé brut ; **deux** sont de vrais
recouvrements :

| Méthode | Stardropium 0.4.0 | UltraSmooth 2.9.23 | Verdict |
|---|---|---|---|
| `CraftingRecipe.doesFarmerHaveIngredientsInInventory` | préfixe (`CraftingMenuOptimizationModule`, index d'ingrédients par image) | préfixe (`CraftingCatalogOptimizer`, garde `EnableCraftingCatalogOptimizer`) | **partagée** |
| `GameLocation.isCollidingPosition` | transpileur (`HotPathAllocationOptimizationModule`, délégués de `_TestCornersTiles`) | préfixe (`BarnDoorwayOptimizer`, passage des portes de grange et poulailler) | **partagée** |
| `CraftingPage.getContainerContents` | préfixe | simple délégué (lecture), non patchée | écartée |
| `CraftingRecipe.ItemMatchesForCrafting` | simple recherche (détection de patch étranger) | préfixe (`ItemQueryBitmaskEngine`) | écartée |
| `PathFindController.isPositionImpassableForNPCSchedule` | délégué (lecture) | délégué (lecture) | écartée |

Les 16 recouvrements relevés en 0.3.0 tiennent tous ; aucune cible du
catalogue n'a disparu de la 0.4.0. Les cinq typées par variable
(`SaveGamePatcher.FindAndRemoveModNodes`, `getSaveEnumerator`, `SetFlip`,
`SetRotationValue`, `GetTilesByProperty`) sont toujours dans le code.

**Le garde de conflit** : `HarmonyConflictGuard.HasExternalPrefixOrTranspiler`
(55 lignes, neuf en 0.4.0). Pour la fabrication, Stardropium contrôle les
préfixes étrangers sur `getContainerContents` et
`doesFarmerHaveIngredientsInInventory` (et tout patch étranger sur
`ItemMatchesForCrafting`, `getItemCount`, `getItemCountInList`) et **s'efface**
s'il en trouve : l'empilement avec UltraSmooth est donc amorti de ce côté. Ce
n'est pas vérifié pour `isCollidingPosition`, où les deux patches sont d'espèces
différentes (transpileur, préfixe) et s'enchaînent sans se gêner.

## Modules neufs de 0.4.0 — aucun recouvrement

- **Content Patcher** (`ContentPatcherOptimizationModule`) : cinq cibles dans le
  code de Content Patcher (`TokenString.UsesToken`,
  `Patch.NormalizeLocalAssetPath`, `LocalContext.SetLocalValue`,
  `InternalExtensions.SplitValuesUnique`, `RangeValueProvider.GetValues`).
  UltraSmooth ne **patche** aucune des cinq : il lit `SplitValuesUnique` et
  `GetValues` par réflexion pour ses propres expressions compilées, et ses
  patches Content Patcher visent d'autres méthodes (`Condition.UpdateContext`,
  `PatchManager`, `ModTokenContext`…).
- Chargeur de données (`DataLoaderCacheModule`, une trentaine de
  `DataLoader.*`), recherche de personnages, floraison des buissons, allocations
  des chemins chauds : aucune cible nommée commune avec les cinq autres mods du
  catalogue.
- Radiance 2.5.2 × UltraSmooth 2.9.23 : **identique** à 2.5.1 × 2.9.6 (mêmes dix
  cibles littérales plus le champ `XnaDisplayDevice.m_tileSheetTextures`, lu et
  non patché). Radiance × Stardropium : mêmes cinq méthodes.
  StardewOptimizer, Speedy et Loading Optimizer : inchangés.

## Limites

- La DLL 0.4.0 n'est pas décompilée : si la version publiée sur Nexus diverge
  du commit, la mesure est à refaire. Dès que le parc la porte, relancer le
  relevé sur la DLL.
- Les balayages dynamiques (méthodes posées par parcours de sous-classes)
  ne sont **pas relevés** dans les modules neufs : le relevé ne voit que les
  cibles nommées. Un recouvrement par balayage resterait invisible ici.
