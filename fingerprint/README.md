# Empreinte digitale (Dell XPS 15 9500)

Le lecteur est dans le bouton d'alimentation : un Goodix `27c6:533c`, de la famille « 53xc ».
La `libfprint` standard ne le prend pas en charge ; il lui faut le pilote de Dell.

## Installer

```sh
~/Projets/dotfiles/fingerprint/setup-fingerprint.sh
```

Dans un terminal : paru et sudo posent des questions, et il faut poser le doigt sur le capteur.
Le script installe le pilote et fprintd, enregistre un doigt s'il n'y en a pas encore, vérifie
qu'il est reconnu (sinon il s'arrête là), puis ajoute l'empreinte à sudo et à polkit. Il peut
être relancé sans risque : ce qui est déjà fait est sauté.

## Les 3 paquets

```
doigt → capteur → pilote Dell → libfprint-tod → fprintd → écran de verrouillage / sudo / polkit
```

| Paquet | Rôle |
|---|---|
| `libfprint-goodix-53xc` (AUR) | le pilote de Dell pour le capteur, `libfprint-tod-goodix-53xc-0.0.6.so`, et sa règle udev |
| `libfprint-tod` (AUR) | la bibliothèque des lecteurs d'empreintes, en variante qui charge les pilotes « TOD » comme celui de Dell ; elle remplace `libfprint` |
| `fprintd` | le service qui enregistre et vérifie les empreintes ; verrouillage, sudo et polkit passent par lui |

Les deux premiers viennent de l'AUR : `paru -Syu` les met à jour, pas `pacman -Syu`.
`fprintd-list` affiche le pilote : « Goodix Fingerprint Sensor 53xc ».

### Les autres paquets Goodix de l'AUR

- `libfprint-2-tod1-xps9300-bin` : le même pilote de Dell, pris dans son dépôt git plutôt que
  dans son `.deb`. Même compilation (même BuildID), même code machine ; seule une section de
  commentaire du compilateur diffère. Le « 9300 » vient de l'ordinateur de qui a fait le
  paquet : le XPS 13 9300 a le même capteur. L'un ou l'autre, pas les deux (mêmes fichiers).
- `libfprint-2-tod1-goodix`, malgré son nom, est pour un autre capteur (`550a`, Lenovo) : il ne
  marche pas ici.

## Où l'empreinte sert

- **Écran de verrouillage** : rien à configurer, Plasma a déjà son service PAM
  `kde-fingerprint`, actif dès qu'un doigt est enregistré. Le mot de passe reste accepté.
- **sudo** : une ligne en tête de `/etc/pam.d/sudo` (le fichier qui dit à sudo comment
  vérifier que c'est toi). L'empreinte d'abord, 2 essais en 10 s, puis le mot de passe :

  ```sh
  sudo sed -i '0,/^auth/{s//auth sufficient pam_fprintd.so max-tries=2 timeout=10 # chwd-fprintd\n&/}' /etc/pam.d/sudo
  ```

  C'est la ligne de CachyOS (le profil `fprint` de chwd), avec son repère `# chwd-fprintd`,
  et un délai plus court que celui par défaut (3 essais). Garder un terminal ouvert et tester
  dans un autre : `sudo -k; sudo true`. Avec `sufficient`, une empreinte qui échoue (ou un
  fprintd absent) laisse sudo passer au mot de passe.
- **polkit** : les fenêtres « Authentification requise » des applications graphiques (mise à jour
  du système, Paramètres système, Discover…). Sans rien faire, elles ne demandent que le mot de
  passe : chwd n'ajoute l'empreinte qu'à sudo, et le fichier de polkit,
  `/usr/lib/pam.d/polkit-1`, renvoie seulement à `system-auth`. On ne touche pas à ce fichier
  (une mise à jour l'écraserait) : on en met une copie dans `/etc/pam.d/`, qui passe avant, avec
  la même ligne que pour sudo :

  ```sh
  sudo cp /usr/lib/pam.d/polkit-1 /etc/pam.d/polkit-1
  sudo sed -i '0,/^auth/{s//auth       sufficient   pam_fprintd.so max-tries=2 timeout=10\n&/}' /etc/pam.d/polkit-1
  ```

  Tester : `pkexec true`. L'empreinte est demandée d'abord ; pour taper le mot de passe, attendre
  les 10 s ou rater deux fois. Seul défaut : la copie ne suit pas les changements que polkit
  ferait un jour à son propre fichier (rare, et ce fichier ne fait que renvoyer à `system-auth`).
- **Connexion au démarrage** : non, exprès. Le mot de passe y ouvre aussi le portefeuille KWallet.

### Pourquoi pas `chwd -a` ?

CachyOS a un profil `fprint` dans chwd, qui installe fprintd et ajoute l'empreinte à sudo. Il
ne se déclenche pas ici :

- chwd reconnaît un lecteur d'après une liste de modèles, `/var/lib/chwd/ids/fprint.ids` :
  ceux que la `libfprint` standard prend en charge. Le `533c` n'y est pas, puisqu'il lui faut
  le pilote de Dell. `chwd --list` ne montre donc pas de lecteur d'empreintes sur ce PC ;
- même forcé, le profil n'installerait que `fprintd`, des dépôts : chwd ne sait rien de
  l'AUR, donc ni `libfprint-tod` ni le pilote de Dell.

D'où la ligne à la main ci-dessus, au format de chwd et avec son repère : chwd la reconnaît
comme la sienne, ne l'ajouterait pas une deuxième fois, et l'enlèverait s'il retirait son profil.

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
3. Réparer : `paru -S libfprint-tod libfprint-goodix-53xc`.

Le mot de passe marche toujours, au verrouillage comme pour sudo et polkit : on ne reste pas bloqué.

## Tout enlever

D'abord sudo et polkit, ensuite les paquets :

```sh
sudo sed -i '/# chwd-fprintd/d' /etc/pam.d/sudo
sudo rm /etc/pam.d/polkit-1    # polkit retombe sur son fichier de /usr/lib/pam.d/
sudo pacman -Rns fprintd libfprint-goodix-53xc libfprint-tod
```
