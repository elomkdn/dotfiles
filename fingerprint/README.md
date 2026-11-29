# Empreinte digitale (Dell XPS 15 9500)

Le lecteur est dans le bouton d'alimentation : un Goodix `27c6:533c`, de la famille « 53xc ».
La `libfprint` standard ne le prend pas en charge ; il lui faut le pilote de Dell.

## Installer

```sh
~/Projets/dotfiles/fingerprint/setup-fingerprint.sh
```

Dans un terminal : paru et sudo posent des questions, et il faut poser le doigt sur le capteur.
Le script installe le pilote et fprintd, enregistre un doigt s'il n'y en a pas encore, vérifie
qu'il est reconnu (sinon il s'arrête là), puis ajoute l'empreinte à sudo. Il peut être relancé
sans risque : ce qui est déjà fait est sauté.

## Les 3 paquets

```
doigt → capteur → pilote Dell → libfprint-tod → fprintd → écran de verrouillage / sudo
```

| Paquet | Rôle |
|---|---|
| `libfprint-2-tod1-xps9300-bin` (AUR) | le pilote de Dell pour le capteur |
| `libfprint-tod` (AUR) | la bibliothèque des lecteurs d'empreintes, en variante qui charge les pilotes « TOD » comme celui de Dell ; elle remplace `libfprint` |
| `fprintd` | le service qui enregistre et vérifie les empreintes ; verrouillage et sudo passent par lui |

Les deux premiers viennent de l'AUR : `paru -Syu` les met à jour, pas `pacman -Syu`.

### « xps9300 » sur un XPS 15 9500 ?

Le nom vient de l'ordinateur de la personne qui a fait le paquet ; ce qui compte, c'est le
capteur, le même sur le XPS 13 9300 et le XPS 15 9500. Le paquet installe
`libfprint-tod-goodix-53xc-0.0.6.so`, le pilote « 53xc » de Dell, et `fprintd-list` affiche
« Goodix Fingerprint Sensor 53xc ».

- `libfprint-goodix-53xc` (AUR) installe exactement le même fichier, pris dans le `.deb` de
  Dell plutôt que dans son dépôt git : l'un ou l'autre, pas les deux.
- `libfprint-2-tod1-goodix`, malgré son nom, est pour un autre capteur (`550a`, Lenovo) : il ne
  marche pas ici.

## Où l'empreinte sert

- **Écran de verrouillage** : rien à configurer, Plasma a déjà son service PAM
  `kde-fingerprint`, actif dès qu'un doigt est enregistré. Le mot de passe reste accepté.
- **sudo** : une ligne en tête de `/etc/pam.d/sudo` (le fichier qui dit à sudo comment
  vérifier que c'est toi). L'empreinte d'abord, 2 essais en 10 s, puis le mot de passe :

  ```sh
  sudo cp /etc/pam.d/sudo /etc/pam.d/sudo.bak
  sudo sed -i '0,/^auth/s//-auth\t\tsufficient\tpam_fprintd.so max-tries=2 timeout=10\n&/' /etc/pam.d/sudo
  ```

  Garder un terminal ouvert et tester dans un autre : `sudo -k; sudo true`.
- **Connexion au démarrage** : non, exprès. Le mot de passe y ouvre aussi le portefeuille KWallet.

## Gérer ses doigts

Le plus simple : *Paramètres système → Utilisateurs → son compte → Configurer
l'authentification par empreinte*. Ou :

| Pour… | Commande |
|---|---|
| voir les doigts enregistrés | `fprintd-list $USER` |
| tester | `fprintd-verify` |
| ajouter un doigt | `fprintd-enroll -f right-index-finger` |
| tout effacer | `fprintd-delete $USER` |

## Si ça ne marche plus

1. `fprintd-verify`. S'il répond « No devices available », le pilote a sauté.
2. Cause la plus probable : une mise à jour qui remplace `libfprint-tod` par la `libfprint`
   standard. Si paru ou pacman propose ce remplacement : refuser.
3. Réparer : `paru -S libfprint-tod libfprint-2-tod1-xps9300-bin`.

Le mot de passe marche toujours, au verrouillage comme pour sudo : on ne reste pas bloqué.

## Tout enlever

```sh
sudo cp /etc/pam.d/sudo.bak /etc/pam.d/sudo      # si l'empreinte a été ajoutée à sudo
sudo pacman -Rns fprintd libfprint-2-tod1-xps9300-bin libfprint-tod
```
