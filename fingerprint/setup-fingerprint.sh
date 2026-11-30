#!/usr/bin/env bash
#
# Empreinte digitale sur le Dell XPS (lecteur Goodix 27c6:533c, dans le bouton d'alimentation) :
# pour l'écran de verrouillage de Plasma, pour sudo et pour polkit (les fenêtres « Authentification
# requise » des applications graphiques : mises à jour, Paramètres système…).
#
# 1. le pilote : libfprint-tod et le pilote de Dell pour les Goodix 53xc, libfprint-goodix-53xc (AUR) ;
# 2. fprintd ;
# 3. l'enregistrement d'un doigt, puis une vérification : sans empreinte reconnue, le script
#    s'arrête là, sans toucher à sudo ;
# 4. sudo : l'empreinte d'abord (2 essais, 10 s), le mot de passe ensuite. La ligne est celle du
#    profil fprint de chwd (CachyOS), avec son repère « # chwd-fprintd » : chwd la reconnaît.
# 5. polkit : la même ligne, dans une copie de /usr/lib/pam.d/polkit-1 placée dans /etc/pam.d/
#    (qui a priorité, et qu'une mise à jour n'écrase pas).
#
# L'écran de verrouillage n'a rien à faire : Plasma a déjà son service PAM kde-fingerprint, qui
# s'active tout seul dès que fprintd a une empreinte enregistrée.
#
# À lancer dans un terminal (paru et sudo posent des questions) : ./setup-fingerprint.sh
# Pour revenir en arrière sur sudo : sudo sed -i '/# chwd-fprintd/d' /etc/pam.d/sudo
# Pour revenir en arrière sur polkit : sudo rm /etc/pam.d/polkit-1

set -euo pipefail

if ! lsusb | grep -qi '27c6:533c'; then
  echo "Pas de lecteur Goodix 27c6:533c : ce script est fait pour lui." >&2
  exit 1
fi

echo "== 1/5  Pilote du lecteur"
# la clé de l'auteur de libfprint-tod, qui signe ses sources
gpg --list-keys D4C501DA48EB797A081750939449C2F50996635F >/dev/null 2>&1 ||
  gpg --recv-keys D4C501DA48EB797A081750939449C2F50996635F
paru -S --needed --nocheck libfprint-tod libfprint-goodix-53xc

echo "== 2/5  fprintd"
paru -S --needed fprintd
# la règle udev du pilote, pour le lecteur déjà branché
sudo udevadm control --reload-rules
sudo udevadm trigger --subsystem-match=usb --attr-match=idVendor=27c6

echo "== 3/5  Enregistrement"
if fprintd-list "$USER" 2>/dev/null | grep -q ' - #'; then
  echo "Un doigt est déjà enregistré :"
  fprintd-list "$USER" | grep ' - #'
else
  echo "Pose l'index droit sur le bouton d'alimentation, puis relève-le, autant de fois que demandé."
  fprintd-enroll -f right-index-finger
fi
echo "Vérification : pose un doigt enregistré."
fprintd-verify

echo "== 4/5  sudo"
if grep -q pam_fprintd /etc/pam.d/sudo; then
  echo "sudo accepte déjà l'empreinte."
else
  sudo sed -i '0,/^auth/{s//auth sufficient pam_fprintd.so max-tries=2 timeout=10 # chwd-fprintd\n&/}' /etc/pam.d/sudo
fi
cat /etc/pam.d/sudo

echo "== 5/5  polkit"
if grep -q pam_fprintd /etc/pam.d/polkit-1 2>/dev/null; then
  echo "polkit accepte déjà l'empreinte."
else
  # une copie du fichier de polkit dans /etc/pam.d/, qui passe avant /usr/lib/pam.d/
  [ -e /etc/pam.d/polkit-1 ] || sudo cp /usr/lib/pam.d/polkit-1 /etc/pam.d/polkit-1
  sudo sed -i '0,/^auth/{s//auth       sufficient   pam_fprintd.so max-tries=2 timeout=10\n&/}' /etc/pam.d/polkit-1
fi
cat /etc/pam.d/polkit-1

cat <<'EOF'

C'est fait. Garde ce terminal ouvert et teste dans un NOUVEAU terminal :
  sudo -k; sudo true      → l'empreinte est demandée, puis le mot de passe si elle échoue
  pkexec true             → pareil, dans la fenêtre « Authentification requise »
Et verrouille l'écran (Meta+L) : pose le doigt sur le bouton d'alimentation.
EOF
