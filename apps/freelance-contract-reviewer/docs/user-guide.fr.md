# Freelance Contract Reviewer : guide d’utilisation

[English](user-guide.md) · [Русский](user-guide.ru.md) · [Español](user-guide.es.md) · **Français** · [简体中文](user-guide.zh.md)

## Ce que fait l’application

L’application lit le contrat sur votre ordinateur, y occulte les noms, les montants et les dates, et vous montre le texte
qui serait envoyé. Rien ne quitte l’ordinateur avant votre accord. Une bibliothèque de clauses vérifie ensuite les clauses
que vous avez approuvées.

**État au 27 décembre 2026.** Aucune bibliothèque de clauses n’est encore en vente sur le hub, et modelmarket.dev n’ouvre un
canal de paiement que contre un dépôt on-chain, que cette version ne sait pas faire. Aujourd’hui, la première moitié
fonctionne : obtenir un texte propre et le copier avec **Copier ce texte**.

```mermaid
flowchart LR
  F["DOCX, TXT ou texte collé"] --> R["Lecture sur cet ordinateur"]
  R --> H["Noms, montants et dates occultés"]
  H --> Y{"Vous lisez et corrigez"}
  Y -->|"copie"| C["Texte propre pour votre usage"]
  Y -->|"vous acceptez"| S["Seulement les parties cochées"]
  S --> B["Hub"]
  B --> P["Fournisseur de la bibliothèque"]
  P -->|"réponse avec des balises"| V["Valeurs occultées rétablies ici"]
```

## Vérifier un contrat

1. Ouvrez **Vérification** et appuyez sur **Choisir un fichier**, ou collez le texte et appuyez sur **Utiliser ce texte**.
2. Lisez **Ce qui sera envoyé**. Les conditions numérotées sont cochées ; les parties au début et les signatures à la fin ne le
   sont pas.
3. Corrigez. Appuyez sur × à côté d’une valeur pour la laisser visible. Occultez le reste avec **Occulter un autre mot ou une autre phrase**. Les mots
   de la liste **Encore visibles, et peut-être des noms** sont soulignés dans le texte : occultez ceux qui sont des noms.
4. Appuyez sur **Chercher une bibliothèque de clauses**. S’il y en a une, vous voyez son nom, son prix et son fournisseur.
5. Cochez l’accord et envoyez. Toute modification du texte retire la coche, car votre accord portait sur le texte lu.
6. La réponse contient les balises, et l’application y rétablit vos valeurs sur cet ordinateur.

## Ce qui est occulté et ce qui reste

| Occulté | Balise |
|---|---|
| Noms de personnes, d’entreprises, de projets et de produits | `[NAME_1]` |
| Montants en chiffres et en lettres, tarifs horaires | `[AMOUNT_1]` |
| Dates du calendrier | `[DATE_1]` |
| Adresses e-mail, téléphones, liens et pseudos | `[EMAIL_1]`, `[PHONE_1]`, `[LINK_1]` |
| Adresses postales | `[ADDRESS_1]` |
| Comptes bancaires, cartes, numéros fiscaux et d’immatriculation, adresses de cryptomonnaies | `[NUMBER_1]` |

Une valeur garde la même balise dans tout le contrat : la clause dit donc toujours qui doit quoi à qui.

Ce dont la vérification a besoin reste : les pourcentages, les délais comme « 30 jours », les numéros de lois et
d’articles, le pays ou l’État dont le droit s’applique, et les rôles comme « Client ».

## Ce que la recherche peut manquer

- Un nom qui n’apparaît que comme premier mot d’une phrase. Il figure dans **Encore visibles, et peut-être des noms**.
- Les noms dans une écriture sans majuscules, comme le chinois ou l’arabe. L’application le signale.
- Les noms isolés dans un texte allemand, où chaque nom commun prend une majuscule. Elle le signale aussi.
- Une description qui désigne une personne sans la nommer, comme « le seul dentiste du village ».

La recherche est testée sur des contrats en anglais, en russe et en espagnol, et sur des phrases isolées en allemand et en
français. Lisez le texte avant de l’envoyer.

## Ce qui quitte l’ordinateur

| Étape | Ce qui est envoyé |
|---|---|
| Choisir un fichier, occulter, copier | Rien |
| **Chercher une bibliothèque de clauses** | Une phrase de recherche fixe et la catégorie « legal », rien du contrat |
| Envoyer | Les parties cochées, exactement comme affichées. Le fichier et son nom ne sont pas envoyés |

Le hub et le fournisseur peuvent lire ce que vous envoyez : aucune enclave n’est utilisée. Le hub signe un reçu avec les
empreintes (digest) de l’entrée et de la réponse.

## Fichiers

- DOCX et TXT (UTF-8 ou UTF-16), jusqu’à 10 Mo et 200 000 caractères.
- Pour un PDF, ouvrez-le, copiez le texte et collez-le. Un scan n’a pas de texte à copier.
- D’un DOCX, seul le texte principal est lu. Les en-têtes, pieds de page, notes et commentaires ne le sont pas.

## En cas de problème

| Message | Que faire |
|---|---|
| Pour chercher une bibliothèque, ajoutez la clé du portefeuille dans Paramètres. Rien n’a été envoyé. | Enregistrez une clé dans **Paramètres** |
| Personne ne vend de bibliothèque de clauses sur le hub en ce moment. Rien du contrat n’a été envoyé. Vous pouvez copier le texte sans les noms et l’utiliser ailleurs. | Appuyez sur **Copier ce texte** |
| Le texte n’est pas en UTF-8. Enregistrez-le en UTF-8 ou collez le texte. | Enregistrez à nouveau le fichier en UTF-8 |
| Seuls les fichiers .docx et .txt sont lus ici. D’un PDF, copiez le texte et collez-le. | Convertissez un ancien `.doc` en `.docx` |

Une remarque est un indice, pas un conseil juridique.

[Cas d’usage](user-cases.md) · [Intégration du SDK](sdk-integration.md) · [Architecture](architecture.md) (en anglais)
