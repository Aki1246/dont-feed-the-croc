#!/bin/sh
# Copie le jeu (racine du dépôt) dans l'application, sans les parties propres au site web.
set -e
cd "$(dirname "$0")"
mkdir -p App/Jeu
cp ../fonts.css ../icon-180.png ../icon-192.png App/Jeu/
sed -e 's/maximum-scale=1,user-scalable=no/&,viewport-fit=cover/' \
    -e 's#<link rel="manifest" href="manifest.webmanifest">##' \
    -e "s#<script>if('serviceWorker' in navigator).*</script></body>#</body>#" ../index.html > App/Jeu/index.html
grep -q viewport-fit=cover App/Jeu/index.html
! grep -q serviceWorker App/Jeu/index.html
